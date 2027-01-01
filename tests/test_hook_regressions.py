import json
import os
import subprocess
import tempfile
import unittest
from pathlib import Path
import tomllib


ROOT = Path(__file__).resolve().parents[1]
HOOKS = ROOT / "home" / "hooks"
CLASSIFIER = HOOKS / "classify-test-lint.py"
MARKER = HOOKS / "test-lint-mark.sh"
GATE = HOOKS / "enforce-test-lint-gate.sh"
HOST_TOOLCHAIN = HOOKS / "block-host-toolchain.sh"


class HookRegressionTests(unittest.TestCase):
    def classify(self, *command):
        result = subprocess.run(
            ["python3", str(CLASSIFIER), *command],
            cwd=ROOT,
            check=True,
            capture_output=True,
            text=True,
        )
        return set(result.stdout.split())

    def test_codex_configuration_parses(self):
        import json

        hooks = json.loads((ROOT / "home" / "hooks.json").read_text())
        self.assertIsInstance(hooks.get("hooks"), dict)
        for path in (ROOT / "home").rglob("*.toml"):
            with self.subTest(path=path.relative_to(ROOT)):
                with path.open("rb") as stream:
                    self.assertIsInstance(tomllib.load(stream), dict)

    def test_actionlint_docker_entrypoint_forms_are_lint(self):
        commands = (
            ("docker", "run", "--rm", "rhysd/actionlint:latest"),
            ("docker", "run", "--rm", "--entrypoint", "actionlint", "rhysd/actionlint:latest"),
            ("docker", "run", "--rm", "--entrypoint=/usr/bin/actionlint", "rhysd/actionlint:v1.7", "-color"),
            ("docker", "run", "--rm", "rhysd/actionlint:latest", "actionlint", "-color"),
        )
        for command in commands:
            with self.subTest(command=command):
                self.assertIn("lint", self.classify(*command))

    def test_blood_test_records_test_and_lint_for_commit_gate(self):
        with tempfile.TemporaryDirectory() as temp_root:
            project = Path(temp_root) / "climgr" / "blood"
            project.mkdir(parents=True)
            (project / ".git").mkdir()
            (project / "package.blood").write_text("name = \"blood\"\n")
            session = "hook-regression"
            env = {**os.environ, "TMPDIR": temp_root}
            event = {
                "session_id": session,
                "cwd": str(project),
                "tool_name": "Bash",
                "tool_input": {
                    "command": 'bash "test-lint-run.sh" test -- timeout -k 30 600 make test'
                },
                "tool_response": "CODEX_TEST_LINT_GATE_V1:PASS:test",
            }
            marked = subprocess.run(
                ["bash", str(MARKER)],
                input=json.dumps(event),
                env=env,
                text=True,
                capture_output=True,
            )
            self.assertEqual(marked.returncode, 0, marked.stderr)

            marker_dir = Path(temp_root) / "codex-hooks" / "test-lint-guard" / session
            canonical_project = str(project.resolve())
            for name in ("test", "lint"):
                self.assertIn(canonical_project, (marker_dir / name).read_text())

            gate_event = {
                "session_id": session,
                "cwd": str(project),
                "tool_name": "Bash",
                "tool_input": {"command": "gitcommit --dir . all"},
            }
            passed = subprocess.run(
                ["bash", str(GATE)],
                input=json.dumps(gate_event),
                env=env,
                cwd=project,
                text=True,
                capture_output=True,
            )
            self.assertEqual(passed.returncode, 0, passed.stderr)

            (marker_dir / "lint").unlink()
            blocked = subprocess.run(
                ["bash", str(GATE)],
                input=json.dumps(gate_event),
                env=env,
                cwd=project,
                text=True,
                capture_output=True,
            )
            self.assertNotEqual(blocked.returncode, 0)
            self.assertIn(f"{marker_dir}/lint", blocked.stderr)
            self.assertIn(canonical_project, blocked.stderr)

    def test_make_lint_records_lint_for_commit_gate(self):
        with tempfile.TemporaryDirectory() as temp_root:
            project = Path(temp_root) / "climgr" / "sample"
            project.mkdir(parents=True)
            (project / ".git").mkdir()
            session = "make-lint-regression"
            env = {**os.environ, "TMPDIR": temp_root}
            event = {
                "session_id": session,
                "cwd": str(project),
                "tool_name": "Bash",
                "tool_input": {
                    "command": 'bash "test-lint-run.sh" lint -- make lint'
                },
                "tool_response": "CODEX_TEST_LINT_GATE_V1:PASS:lint",
            }
            marked = subprocess.run(
                ["bash", str(MARKER)], input=json.dumps(event), env=env,
                text=True, capture_output=True,
            )
            self.assertEqual(marked.returncode, 0, marked.stderr)
            marker = Path(temp_root) / "codex-hooks" / "test-lint-guard" / session / "lint"
            self.assertIn(str(project.resolve()), marker.read_text())

    def test_toolchain_guidance_mounts_project_temp_and_blood_cache(self):
        with tempfile.TemporaryDirectory() as temp_root:
            project = Path(temp_root) / "climgr" / "blood"
            project.mkdir(parents=True)
            (project / ".git").mkdir()
            (project / "package.blood").write_text("name = \"blood\"\n")
            env = {**os.environ, "TMPDIR": temp_root}
            event = {
                "cwd": str(project),
                "tool_name": "Bash",
                "tool_input": {"command": "blood test"},
            }
            result = subprocess.run(
                ["bash", str(HOST_TOOLCHAIN)],
                input=json.dumps(event),
                env=env,
                text=True,
                capture_output=True,
            )
            self.assertEqual(result.returncode, 2, result.stdout + result.stderr)
            temp_path = str(project.parent / project.name)
            self.assertIn(f'-v "{temp_path}:{temp_path}"', result.stdout)
            self.assertIn("blood/pkgs", result.stdout)
            self.assertIn("BLOOD_PKG_CACHE", result.stdout)
            self.assertNotIn("blood/cache", result.stdout)


if __name__ == "__main__":
    unittest.main()
