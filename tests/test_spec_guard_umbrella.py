import hashlib
import json
import os
import re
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


def run_apply_patch(payload, temp_root, file_path="src/new_module.py"):
    environment = os.environ.copy()
    environment["TMPDIR"] = str(temp_root)
    patch = f"*** Begin Patch\n*** Add File: {file_path}\n+value = 1\n*** End Patch"
    apply_payload = {
        "cwd": payload["cwd"],
        "session_id": payload["session_id"],
        "tool_input": {"command": patch},
    }
    if "agent_id" in payload:
        apply_payload["agent_id"] = payload["agent_id"]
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
        (self.umbrella / "AI.md").write_text(
            "# Updated umbrella rules\n", encoding="utf-8"
        )

        stale = run_hook(
            "spec-guard.sh", self.payload("Write", self.edit_path), self.temp_root
        )
        self.assertEqual(stale.returncode, 2, stale.stderr)
        self.assertIn("changed on disk since it was read", stale.stdout)

    def test_github_umbrella_path_is_supported(self):
        (self.umbrella / ".github").mkdir()
        ai_file = self.umbrella / ".github/AI.md"
        ai_file.write_text("# GitHub umbrella rules\n", encoding="utf-8")
        unrelated = self.temp_root / "unrelated"
        unrelated.mkdir()
        (unrelated / ".git").mkdir()

        root_payload = self.payload("Read", self.umbrella / "AI.md")
        root_payload["cwd"] = str(unrelated)
        root_read = run_read_marker(root_payload, self.temp_root)
        self.assertEqual(root_read.returncode, 0, root_read.stderr)
        blocked_payload = self.payload("Write", self.edit_path)
        blocked_payload["cwd"] = str(self.child)
        blocked = run_hook("spec-guard.sh", blocked_payload, self.temp_root)
        self.assertEqual(blocked.returncode, 2, blocked.stderr)

        umbrella_payload = self.payload("Read", os.path.relpath(ai_file, unrelated))
        umbrella_payload["cwd"] = str(unrelated)
        marked = run_read_marker(
            umbrella_payload,
            self.temp_root,
        )
        self.assertEqual(marked.returncode, 0, marked.stderr)
        edit_payload = self.payload("Write", self.edit_path)
        edit_payload["cwd"] = str(self.child)
        allowed = run_apply_patch(
            edit_payload,
            self.temp_root,
        )
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_github_umbrella_read_allows_patch_without_pretool_agent_id(self):
        github_dir = self.umbrella / ".github"
        github_dir.mkdir()
        umbrella_ai = github_dir / "AI.md"
        umbrella_ai.write_text(
            "# Organization rules\n\n## Volumes\nKeep app data persistent.\n",
            encoding="utf-8",
        )
        read_payload = {
            "tool_name": "Read",
            "session_id": self.session,
            "agent_id": "agent-same-session",
            "cwd": str(self.child),
            "tool_input": {"file_path": str(umbrella_ai)},
        }

        pre_read = run_hook("spec-guard-mark.sh", read_payload, self.temp_root)
        self.assertEqual(pre_read.returncode, 0, pre_read.stderr)
        for command in (
            f"cat {umbrella_ai}",
            f"sed -n '1,20p' {umbrella_ai}",
        ):
            bash_read = {
                "tool_name": "Bash",
                "session_id": self.session,
                "cwd": str(self.child),
                "tool_input": {"command": command},
            }
            post_read = run_read_marker(bash_read, self.temp_root)
            self.assertEqual(post_read.returncode, 0, post_read.stderr)

        marker = self.temp_root / "codex-hooks/spec-guard" / self.session / "read"
        self.assertIn(str(self.umbrella.resolve()), marker.read_text(encoding="utf-8"))
        patch_payload = dict(read_payload)
        patch_payload.pop("agent_id")
        allowed = run_apply_patch(patch_payload, self.temp_root)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_legacy_agent_marker_allows_patch_after_guard_upgrade(self):
        agent_dir = (
            self.temp_root
            / "codex-hooks/spec-guard"
            / self.session
            / "agents/previous-agent"
        )
        agent_dir.mkdir(parents=True)
        umbrella = self.umbrella.resolve()
        (agent_dir / "read").write_text(f"{umbrella}\n", encoding="utf-8")
        fingerprint = hashlib.sha256((self.umbrella / "AI.md").read_bytes()).hexdigest()
        (agent_dir / "fp").write_text(
            f"{umbrella}\t{fingerprint}\n", encoding="utf-8"
        )

        patch_payload = self.payload("Write", self.edit_path)
        patch_payload["cwd"] = str(self.child)
        allowed = run_apply_patch(patch_payload, self.temp_root)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_project_spec_read_is_resolved_from_its_path(self):
        standalone = self.temp_root / "standalone"
        standalone.mkdir()
        (standalone / ".git").mkdir()
        (standalone / "AI.md").write_text("# Project rules\n", encoding="utf-8")
        unrelated = self.temp_root / "unrelated"
        unrelated.mkdir()
        (unrelated / ".git").mkdir()

        read_payload = self.payload(
            "Read", os.path.relpath(standalone / "AI.md", unrelated)
        )
        read_payload["cwd"] = str(unrelated)
        marked = run_read_marker(read_payload, self.temp_root)
        self.assertEqual(marked.returncode, 0, marked.stderr)

        edit_payload = self.payload("Write", standalone / "src/module.py")
        edit_payload["cwd"] = str(standalone)
        allowed = run_apply_patch(
            edit_payload, self.temp_root, str(standalone / "src/new_module.py")
        )
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_bash_display_of_spec_outside_cwd_records_its_scope(self):
        standalone = self.temp_root / "standalone"
        standalone.mkdir()
        (standalone / ".git").mkdir()
        (standalone / "AI.md").write_text("# Project rules\n", encoding="utf-8")
        unrelated = self.temp_root / "unrelated"
        unrelated.mkdir()
        (unrelated / ".git").mkdir()

        read_payload = {
            "tool_name": "Bash",
            "session_id": self.session,
            "cwd": str(unrelated),
            "tool_input": {
                "command": f"sed -n '1,12p' {os.path.relpath(standalone / 'AI.md', unrelated)}"
            },
        }
        marked = run_read_marker(read_payload, self.temp_root)
        self.assertEqual(marked.returncode, 0, marked.stderr)

        edit_payload = self.payload("Write", standalone / "src/module.py")
        edit_payload["cwd"] = str(standalone)
        allowed = run_apply_patch(edit_payload, self.temp_root)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_spec_guard_resolves_relative_write_from_payload_cwd(self):
        standalone = self.temp_root / "standalone"
        standalone.mkdir()
        (standalone / ".git").mkdir()
        (standalone / "AI.md").write_text("# Project rules\n", encoding="utf-8")
        edit_payload = self.payload("Write", "src/module.py")
        edit_payload["cwd"] = str(standalone)

        blocked = run_hook("spec-guard.sh", edit_payload, self.temp_root)
        self.assertEqual(blocked.returncode, 2, blocked.stderr)
        self.assertIn("this project's AI.md/SPEC.md", blocked.stdout)

    def test_post_tool_read_and_bash_markers_are_wired(self):
        hooks = json.loads(
            (PROJECT_DIR / "home/hooks.json").read_text(encoding="utf-8")
        )
        post_tool = hooks["hooks"]["PostToolUse"]
        read_hook = next(
            item for item in post_tool if re.search(item["matcher"], "Read")
        )
        self.assertTrue(
            any("codex-read-mark.py" in hook["command"] for hook in read_hook["hooks"])
        )
        for tool_name in ("Read", "Bash"):
            configured = next(
                item for item in post_tool if re.search(item["matcher"], tool_name)
            )
            self.assertTrue(
                any(
                    "codex-read-mark.py" in hook["command"]
                    for hook in configured["hooks"]
                )
            )

    def test_commit_gate_accepts_the_same_umbrella_marker(self):
        umbrella = self.temp_root / "commit-org"
        project = umbrella / "template"
        project.mkdir(parents=True)
        (project / ".git").mkdir()
        (project / "AI.md").write_text("# Template rules\n", encoding="utf-8")
        (umbrella / ".github").mkdir()
        umbrella_ai = umbrella / ".github/AI.md"
        umbrella_ai.write_text("# Organization rules\n", encoding="utf-8")
        unrelated = self.temp_root / "unrelated"
        unrelated.mkdir()
        (unrelated / ".git").mkdir()
        commit_payload = {
            "tool_name": "Bash",
            "session_id": self.session,
            "cwd": str(unrelated),
            "tool_input": {"command": f"gitcommit --dir {project} all"},
        }

        blocked = run_hook("enforce-test-lint-gate.sh", commit_payload, self.temp_root)
        self.assertEqual(blocked.returncode, 2, blocked.stderr)

        read_payload = self.payload("Read", os.path.relpath(umbrella_ai, unrelated))
        read_payload["cwd"] = str(unrelated)
        marked = run_read_marker(read_payload, self.temp_root)
        self.assertEqual(marked.returncode, 0, marked.stderr)

        allowed = run_hook("enforce-test-lint-gate.sh", commit_payload, self.temp_root)
        self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_spec_guard_relative_path_forms_use_payload_cwd(self):
        project = self.temp_root / "relative-project"
        project.mkdir()
        (project / ".git").mkdir()
        (project / "AI.md").write_text("# Project rules\n", encoding="utf-8")
        for file_path in ("src/module.py", str(project / "src/module.py")):
            payload = self.payload("Write", file_path)
            payload["cwd"] = str(project)
            blocked = run_hook("spec-guard.sh", payload, self.temp_root)
            with self.subTest(file_path=file_path):
                self.assertEqual(blocked.returncode, 2, blocked.stderr)

        for file_path in ("AI.md", str(project / "AI.md")):
            payload = self.payload("Read", file_path)
            payload["cwd"] = str(project)
            marked = run_hook("spec-guard-mark.sh", payload, self.temp_root)
            with self.subTest(read_path=file_path):
                self.assertEqual(marked.returncode, 0, marked.stderr)

        for file_path in ("src/module.py", str(project / "src/module.py")):
            payload = self.payload("Write", file_path)
            payload["cwd"] = str(project)
            allowed = run_hook("spec-guard.sh", payload, self.temp_root)
            with self.subTest(write_path=file_path):
                self.assertEqual(allowed.returncode, 0, allowed.stderr)

    def test_hook_path_resolution_does_not_run_vcs_in_umbrella_directories(self):
        for hook_name in (
            "no-forbidden-files.sh",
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
                self.assertNotIn('["git", "-C"', source)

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
