import json
import os
import subprocess
import sys
import tempfile
import tomllib
import unittest
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parents[1]
CLASSIFIER = PROJECT_DIR / "home/hooks/classify-test-lint.py"
TOOLCHAIN_HOOK = PROJECT_DIR / "home/hooks/block-host-toolchain.sh"
TEST_LINT_MARK_HOOK = PROJECT_DIR / "home/hooks/test-lint-mark.sh"


def classify(*command, cwd=PROJECT_DIR):
    result = subprocess.run(
        [sys.executable, str(CLASSIFIER), *command],
        check=True,
        capture_output=True,
        text=True,
        cwd=cwd,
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

    def test_make_test_is_both_only_for_go_rust_and_blood_templates(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            self.assertEqual(classify("make", "test", cwd=root), {"test"})
            for manifest in ("go.mod", "Cargo.toml", "package.blood", "workspace.blood"):
                with self.subTest(manifest=manifest):
                    (root / manifest).touch()
                    self.assertEqual(classify("make", "test", cwd=root), {"test", "lint"})
                    (root / manifest).unlink()

    def test_blood_commands_are_classified(self):
        commands = (
            (("blood", "test"), {"test"}),
            (("blood", "lint"), {"lint"}),
            (("blood", "check"), {"test", "lint"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_configuration_files_parse(self):
        for path in (PROJECT_DIR / "home/config.toml", *sorted((PROJECT_DIR / "home/agents").glob("*.toml"))):
            with self.subTest(path=path), path.open("rb") as stream:
                self.assertIsInstance(tomllib.load(stream), dict)
        with (PROJECT_DIR / "home/hooks.json").open(encoding="utf-8") as stream:
            self.assertIsInstance(json.load(stream), dict)

    def test_wrapped_gate_commands_are_classified(self):
        commands = (
            (("timeout", "60", "docker", "run", "--rm", "image", "make", "test"), {"test"}),
            (("timeout", "-k", "30", "600", "make", "test"), {"test"}),
            (("timeout", "--kill-after", "30s", "600s", "make", "test"), {"test"}),
            (("timeout", "-s", "TERM", "-k30s", "600s", "make", "test"), {"test"}),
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
        self.assertEqual(classify("bash", "-lc", "echo ./tests/run_tests.sh"), set())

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

    def test_shell_format_and_syntax_checks_are_classified(self):
        commands = (
            (("shellcheck", "home/hooks/protect-host.sh"), {"lint"}),
            (("shfmt", "-d", "home/hooks/protect-host.sh"), {"lint"}),
            (("shfmt", "-l", "home/hooks/protect-host.sh"), {"lint"}),
            (("shfmt", "--diff", "home/hooks/protect-host.sh"), {"lint"}),
            (("bash", "-n", "home/hooks/protect-host.sh"), {"test"}),
            (("sh", "-n", "install.sh"), {"test"}),
            (("zsh", "-n", "home/hooks/example.zsh"), {"test"}),
            (("fish", "-n", "home/hooks/example.fish"), {"test"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_project_test_and_lint_scripts_are_classified(self):
        commands = (
            (("tests/run_tests.sh",), {"test"}),
            (("tests/docker.sh",), {"test"}),
            (("tests/incus.sh",), {"test"}),
            (("tests/virt.sh",), {"test"}),
            (("tests/e2e.sh",), {"test"}),
            (("tests/unit/test_api.sh",), {"test"}),
            (("scripts/check_test_data.sh",), {"test"}),
            (("./test.sh",), {"test"}),
            (("./tests.sh",), {"test"}),
            (("./run_tests.sh",), {"test"}),
            (("bash", "tests/run_tests.sh"), {"test"}),
            (("bash", "-lc", "tests/run_tests.sh"), {"test"}),
            (("tests/lint.sh",), {"lint"}),
            (("scripts/lint_python.sh",), {"lint"}),
            (("./lint.sh",), {"lint"}),
        )
        for command, expected in commands:
            with self.subTest(command=command):
                self.assertEqual(classify(*command), expected)

    def test_marker_records_make_test_through_the_gate_runner(self):
        with tempfile.TemporaryDirectory() as marker_root:
            session_id = "gate-marker-regression"
            payload = {
                "session_id": session_id,
                "cwd": str(PROJECT_DIR),
                "tool_name": "Bash",
                "tool_input": {
                    "command": (
                        f'bash "{PROJECT_DIR / "home/hooks/test-lint-run.sh"}" '
                        "test -- make test"
                    )
                },
                "tool_response": "CODEX_TEST_LINT_GATE_V1:PASS:test",
            }
            env = os.environ.copy()
            env["TMPDIR"] = marker_root
            subprocess.run(
                ["bash", str(TEST_LINT_MARK_HOOK)],
                input=json.dumps(payload),
                check=True,
                text=True,
                env=env,
            )
            marker = (
                Path(marker_root)
                / "codex-hooks/test-lint-guard"
                / session_id
                / "test"
            )
            self.assertTrue(marker.is_file())
            self.assertEqual(marker.read_text().splitlines(), [str(PROJECT_DIR)])

    def test_marker_records_both_for_language_template_make_test(self):
        with tempfile.TemporaryDirectory() as project_root, tempfile.TemporaryDirectory() as marker_root:
            project = Path(project_root)
            (project / "package.blood").touch()
            session_id = "blood-make-test-marker-regression"
            payload = {
                "session_id": session_id,
                "cwd": str(project),
                "tool_name": "Bash",
                "tool_input": {
                    "command": (
                        f'bash "{PROJECT_DIR / "home/hooks/test-lint-run.sh"}" '
                        "both -- make test"
                    )
                },
                "tool_response": "CODEX_TEST_LINT_GATE_V1:PASS:both",
            }
            env = os.environ.copy()
            env["TMPDIR"] = marker_root
            subprocess.run(
                ["bash", str(TEST_LINT_MARK_HOOK)],
                input=json.dumps(payload),
                check=True,
                text=True,
                env=env,
            )
            marker_dir = Path(marker_root) / "codex-hooks/test-lint-guard" / session_id
            self.assertEqual((marker_dir / "test").read_text().splitlines(), [str(project)])
            self.assertEqual((marker_dir / "lint").read_text().splitlines(), [str(project)])

    def test_marker_records_cargo_clippy_through_the_gate_runner(self):
        with tempfile.TemporaryDirectory() as marker_root:
            session_id = "clippy-gate-marker-regression"
            payload = {
                "session_id": session_id,
                "cwd": str(PROJECT_DIR),
                "tool_name": "Bash",
                "tool_input": {
                    "command": (
                        f'bash "{PROJECT_DIR / "home/hooks/test-lint-run.sh"}" '
                        "lint -- cargo clippy --workspace --all-targets"
                    )
                },
                "tool_response": "CODEX_TEST_LINT_GATE_V1:PASS:lint",
            }
            env = os.environ.copy()
            env["TMPDIR"] = marker_root
            subprocess.run(
                ["bash", str(TEST_LINT_MARK_HOOK)],
                input=json.dumps(payload),
                check=True,
                text=True,
                env=env,
            )
            marker = (
                Path(marker_root)
                / "codex-hooks/test-lint-guard"
                / session_id
                / "lint"
            )
            self.assertTrue(marker.is_file())
            self.assertEqual(marker.read_text().splitlines(), [str(PROJECT_DIR)])

    def test_runner_records_lint_marker_after_success(self):
        temp_base = (
            Path(os.environ.get("TMPDIR", Path.home() / ".local/tmp"))
            / "climgr/codex/runs"
        )
        temp_base.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="codex-lint-marker-", dir=temp_base) as temp_root:
            session_id = "lint-runner-marker-regression"
            temp_path = Path(temp_root).resolve()
            home_dir = Path(temp_root) / "home"
            config_dir = home_dir / ".codex"
            config_dir.mkdir(parents=True)
            (config_dir / "hooks.json").write_text('{"hooks":{"PreToolUse":[]}}\n')
            shim_dir = Path(temp_root) / "bin"
            shim_dir.mkdir()
            shellcheck = shim_dir / "shellcheck"
            shellcheck.write_text("#!/bin/sh\nprintf 'stub shellcheck passed\\n'\n")
            shellcheck.chmod(0o755)
            self.assertTrue(shellcheck.resolve().is_relative_to(temp_path))

            env = os.environ.copy()
            env["HOME"] = str(home_dir)
            env["TMPDIR"] = str(Path(temp_root) / "tmp")
            env["CODEX_SESSION_ID"] = session_id
            env["PATH"] = f"{shim_dir}{os.pathsep}{env['PATH']}"
            result = subprocess.run(
                [
                    "bash",
                    str(PROJECT_DIR / "home/hooks/test-lint-run.sh"),
                    "lint",
                    "--",
                    "shellcheck",
                    "home/hooks/test-lint-mark.sh",
                ],
                cwd=PROJECT_DIR,
                capture_output=True,
                text=True,
                env=env,
                check=False,
            )

            marker = (
                Path(temp_root)
                / "tmp/codex-hooks/test-lint-guard"
                / session_id
                / "lint"
            )
            self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
            self.assertIn("CODEX_TEST_LINT_GATE_V1:PASS:lint", result.stdout)
            self.assertIn("stub shellcheck passed", result.stdout)
            self.assertTrue(marker.is_file())
            self.assertEqual(marker.read_text().splitlines(), [str(PROJECT_DIR)])

    def test_bash_syntax_check_does_not_count_as_running_a_test_script(self):
        self.assertEqual(classify("bash", "-n", "tests/test_api.sh"), set())
        self.assertEqual(classify("bash", "-n", "tests/lint.sh"), set())
        self.assertEqual(classify("bash", "-n", "home/hooks/test-lint-mark.sh"), {"test"})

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
                check=False,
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
                check=False,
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
