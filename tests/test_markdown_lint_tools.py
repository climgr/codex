import json
import subprocess
import sys
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]
CLASSIFIER = PROJECT_DIR / "home/hooks/classify-test-lint.py"
TOOLCHAIN_HOOK = PROJECT_DIR / "home/hooks/block-host-toolchain.sh"


def classify(*command):
    result = subprocess.run(
        [sys.executable, str(CLASSIFIER), *command],
        check=True,
        capture_output=True,
        text=True,
    )
    return set(result.stdout.split())


class MarkdownLintToolTests(unittest.TestCase):
    def test_gate_commands_accept_options_before_the_verb(self):
        commands = (
            (("make", "-C", "project", "test"), {"test"}),
            (("make", "-j4", "test"), {"test"}),
            (("go", "-C", "project", "test", "./..."), {"test"}),
            (("go", "-C=project", "vet", "./..."), {"lint"}),
            (("cargo", "+nightly", "test"), {"test"}),
            (("cargo", "+nightly", "check"), {"test"}),
            (("cargo", "+nightly", "clippy"), {"lint"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_wrapped_gate_commands_are_classified(self):
        commands = (
            (("timeout", "60", "docker", "run", "--rm", "image", "make", "test"), {"test"}),
            (("incus", "exec", "codex-test", "--", "go", "test", "./..."), {"test"}),
            (("ssh", "builder", "cargo +nightly clippy"), {"lint"}),
            (("kubectl", "exec", "pod-name", "--", "pytest", "-q"), {"test"}),
            (("kubectl", "run", "tests", "--image", "python:alpine", "--", "pytest", "-q"), {"test"}),
            (("oc", "rsh", "test-pod", "pytest", "-q"), {"test"}),
            (("multipass", "exec", "test-vm", "--", "bats", "tests"), {"test"}),
            (("lxc-attach", "-n", "test-vm", "--", "ginkgo", "-r"), {"test"}),
            (("machinectl", "shell", "test-vm", "/usr/bin/pytest", "-q"), {"test"}),
            (("vagrant", "ssh", "test-vm", "-c", "lein test"), {"test"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_printed_gate_command_is_not_classified(self):
        self.assertEqual(classify("bash", "-lc", "echo 'go test ./...'"), set())

    def test_additional_test_runners_and_linters_are_classified(self):
        commands = (
            (("python3.12", "-m", "pytest"), {"test"}),
            (("lein", "test"), {"test"}),
            (("bats", "tests"), {"test"}),
            (("ginkgo", "-r"), {"test"}),
            (("gotestsum", "./..."), {"test"}),
            (("go-workflow", "test"), {"test"}),
            (("rust-workflow", "test"), {"test"}),
            (("mypy", "src"), {"lint"}),
            (("sqlfluff", "lint", "src"), {"lint"}),
            (("gofumpt", "-l", "src"), {"lint"}),
            (("clang-format", "--dry-run", "src/main.c"), {"lint"}),
            (("dart", "format", "--output=none", "lib"), {"lint"}),
            (("mix", "dialyzer"), {"lint"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_python_test_and_dependency_linter_are_blocked_on_host(self):
        for command in ("pytest tests", "python3 -m pytest tests", "python3 -m mypy src"):
            payload = {
                "tool_name": "Bash",
                "cwd": str(PROJECT_DIR),
                "tool_input": {"command": command},
            }
            result = subprocess.run(
                ["bash", str(TOOLCHAIN_HOOK)],
                cwd=PROJECT_DIR,
                input=json.dumps(payload),
                capture_output=True,
                text=True,
            )
            with self.subTest(command=command):
                self.assertEqual(result.returncode, 2)
                self.assertIn("python:alpine", result.stdout)

    def test_static_text_checker_remains_allowed_on_host(self):
        for command in (
            "hadolint Dockerfile",
            "actionlint .github/workflows/ci.yml",
            "markdownlint README.md",
            "markdownlint-cli2 README.md",
        ):
            payload = {
                "tool_name": "Bash",
                "cwd": str(PROJECT_DIR),
                "tool_input": {"command": command},
            }
            result = subprocess.run(
                ["bash", str(TOOLCHAIN_HOOK)],
                cwd=PROJECT_DIR,
                input=json.dumps(payload),
                capture_output=True,
                text=True,
            )
            with self.subTest(command=command):
                self.assertEqual(result.returncode, 0)

    def test_markdownlint_commands_are_lint(self):
        for executable in ("markdownlint", "markdownlint-cli2"):
            with self.subTest(executable=executable):
                self.assertEqual(classify(executable, "README.md"), {"lint"})

    def test_npx_flags_do_not_hide_markdownlint_cli2(self):
        commands = (
            ("npx", "--yes", "markdownlint-cli2", "README.md"),
            (
                "npx",
                "--yes",
                "--package=markdownlint-cli2",
                "markdownlint-cli2",
                "README.md",
            ),
        )
        for command in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), {"lint"})

    def test_markdownlint_cli2_is_classified_inside_node_container(self):
        self.assertEqual(
            classify(
                "docker",
                "run",
                "--rm",
                "--name",
                "codex-markdownlint-test",
                "node:alpine",
                "sh",
                "-c",
                "npm install --global markdownlint-cli2 && markdownlint-cli2 README.md",
            ),
            {"lint"},
        )


if __name__ == "__main__":
    unittest.main()
