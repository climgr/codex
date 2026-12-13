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
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_printed_gate_command_is_not_classified(self):
        self.assertEqual(classify("bash", "-lc", "echo 'go test ./...'"), set())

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

    def test_direct_markdownlint_tools_suggest_node_container(self):
        for command, package in (
            ("markdownlint", "markdownlint-cli"),
            ("markdownlint-cli2", "markdownlint-cli2"),
        ):
            payload = {
                "tool_name": "Bash",
                "cwd": str(PROJECT_DIR),
                "tool_input": {"command": f"{command} README.md"},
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
                self.assertIn("node:alpine", result.stdout)
                self.assertIn(f"npm install --global {package}", result.stdout)
                self.assertIn(f"&& {command} README.md", result.stdout)


if __name__ == "__main__":
    unittest.main()
