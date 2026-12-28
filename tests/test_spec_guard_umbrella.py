import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]
HOOKS_DIR = PROJECT_DIR / "home/hooks"


def run_hook(name, payload, temp_root):
    environment = os.environ.copy()
    environment["TMPDIR"] = str(temp_root)
    return subprocess.run(
        ["bash", str(HOOKS_DIR / name)],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
        env=environment,
    )


def run_read_marker(payload, temp_root):
    environment = os.environ.copy()
    environment["TMPDIR"] = str(temp_root)
    return subprocess.run(
        [sys.executable, str(PROJECT_DIR / "home/codex-read-mark.py")],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
        env=environment,
    )


def run_apply_patch(payload, temp_root):
    environment = os.environ.copy()
    environment["TMPDIR"] = str(temp_root)
    patch = (
        "*** Begin Patch\n*** Add File: src/new_module.py\n"
        "+value = 1\n*** End Patch"
    )
    apply_payload = {
        "cwd": payload["cwd"],
        "session_id": payload["session_id"],
        "tool_input": {"command": patch},
    }
    return subprocess.run(
        [sys.executable, str(PROJECT_DIR / "home/apply-patch-policy.py")],
        input=json.dumps(apply_payload),
        capture_output=True,
        text=True,
        check=False,
        env=environment,
    )


class UmbrellaSpecGuardTests(unittest.TestCase):
    def setUp(self):
        self.temp_context = tempfile.TemporaryDirectory()
        self.temp_root = Path(self.temp_context.name)
        self.umbrella = self.temp_root / "org"
        self.child = self.umbrella / "project"
        self.child.mkdir(parents=True)
        (self.child / ".git").mkdir()
        (self.umbrella / "AI.md").write_text("# Umbrella rules\n", encoding="utf-8")
        (self.child / "AI.md").write_text("# Child rules\n", encoding="utf-8")
        (self.child / "SPEC.md").write_text("# Child overrides\n", encoding="utf-8")
        self.session = "umbrella-test-session"
        self.edit_path = self.child / "src/module.py"

    def tearDown(self):
        self.temp_context.cleanup()

    def payload(self, tool_name, file_path):
        return {
            "tool_name": tool_name,
            "session_id": self.session,
            "tool_input": {"file_path": str(file_path)},
        }

    def test_umbrella_read_satisfies_guard_and_child_reads_do_not(self):
        blocked = run_hook(
            "spec-guard.sh", self.payload("Write", self.edit_path), self.temp_root
        )
        self.assertEqual(blocked.returncode, 2, blocked.stderr)
        self.assertIn("organization/user AI.md", blocked.stdout)

        child_read = run_hook(
            "spec-guard-mark.sh",
            self.payload("Read", self.child / "AI.md"),
            self.temp_root,
        )
        self.assertEqual(child_read.returncode, 0, child_read.stderr)
        still_blocked = run_hook(
            "spec-guard.sh", self.payload("Write", self.edit_path), self.temp_root
        )
        self.assertEqual(still_blocked.returncode, 2, still_blocked.stderr)

        umbrella_payload = self.payload("Read", self.umbrella / "AI.md")
        umbrella_payload["cwd"] = str(self.child)
        umbrella_read = run_read_marker(
            umbrella_payload,
            self.temp_root,
        )
        self.assertEqual(umbrella_read.returncode, 0, umbrella_read.stderr)
        allowed = run_apply_patch(umbrella_payload, self.temp_root)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_changed_umbrella_spec_requires_a_fresh_read(self):
        marked = run_hook(
            "spec-guard-mark.sh",
            self.payload("Read", self.umbrella / "AI.md"),
            self.temp_root,
        )
        self.assertEqual(marked.returncode, 0, marked.stderr)
        (self.umbrella / "AI.md").write_text("# Updated umbrella rules\n", encoding="utf-8")

        stale = run_hook(
            "spec-guard.sh", self.payload("Write", self.edit_path), self.temp_root
        )
        self.assertEqual(stale.returncode, 2, stale.stderr)
        self.assertIn("changed on disk since it was read", stale.stdout)

    def test_github_umbrella_path_is_supported(self):
        (self.umbrella / "AI.md").unlink()
        (self.umbrella / ".github").mkdir()
        ai_file = self.umbrella / ".github/AI.md"
        ai_file.write_text("# GitHub umbrella rules\n", encoding="utf-8")

        umbrella_payload = self.payload("Read", ai_file)
        umbrella_payload["cwd"] = str(self.child)
        marked = run_read_marker(
            umbrella_payload,
            self.temp_root,
        )
        self.assertEqual(marked.returncode, 0, marked.stderr)
        allowed = run_hook(
            "spec-guard.sh", self.payload("Write", self.edit_path), self.temp_root
        )
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_hook_path_resolution_does_not_run_vcs_in_umbrella_directories(self):
        for hook_name in (
            "spec-guard.sh",
            "spec-guard-mark.sh",
            "session-start.sh",
            "post-compact.sh",
            "test-lint-run.sh",
            "test-lint-mark.sh",
            "block-host-toolchain.sh",
        ):
            with self.subTest(hook=hook_name):
                source = (HOOKS_DIR / hook_name).read_text(encoding="utf-8")
                self.assertNotIn("git rev-parse", source)
                self.assertNotIn('git -C "$PWD"', source)

        read_marker_source = (PROJECT_DIR / "home/codex-read-mark.py").read_text(
            encoding="utf-8"
        )
        self.assertNotIn('"git", "-C"', read_marker_source)

        workflow_source = (HOOKS_DIR / "validate-workflows.sh").read_text(
            encoding="utf-8"
        )
        self.assertLess(
            workflow_source.index('[ -e "$PROJECT_DIR/.git" ] || exit 0'),
            workflow_source.index('git -C "$PROJECT_DIR"'),
        )


if __name__ == "__main__":
    unittest.main()
