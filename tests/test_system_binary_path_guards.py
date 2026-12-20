import json
import os
import subprocess
import sys
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]
HOOKS_DIR = PROJECT_DIR / "home/hooks"


def run_host_guard(command):
    payload = {
        "tool_name": "Bash",
        "cwd": str(PROJECT_DIR),
        "tool_input": {"command": command},
    }
    return subprocess.run(
        ["bash", str(HOOKS_DIR / "protect-host.sh")],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
    )


def run_patch_guard(patch):
    payload = {"cwd": str(PROJECT_DIR), "tool_input": {"command": patch}}
    return subprocess.run(
        [sys.executable, str(PROJECT_DIR / "home/apply-patch-policy.py")],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
        env={**os.environ, "CODEX_HOOK_PHASE": "pre"},
    )


class SystemBinaryPathGuardTests(unittest.TestCase):
    def test_host_guard_blocks_common_direct_writers(self):
        commands = (
            "curl -L https://example.invalid/uname -o /usr/bin/uname",
            "wget https://example.invalid/uname -O /usr/bin/uname",
            "printf test | tee /usr/sbin/service",
            "cp ./uname /bin/uname",
            "cp -t /usr/bin ./uname",
            "tee -a /usr/bin/uname",
        )
        for command in commands:
            with self.subTest(command=command):
                result = run_host_guard(command)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("BLOCKED", result.stdout)

    def test_host_guard_allows_package_manager_install(self):
        result = run_host_guard("sudo dnf reinstall coreutils")
        self.assertEqual(result.returncode, 0, result.stderr)

    def test_patch_guard_blocks_core_binary_paths(self):
        for path in ("/usr/bin/uname", "/usr/sbin/service", "/bin/test-tool"):
            with self.subTest(path=path):
                patch = (
                    f"*** Begin Patch\n*** Add File: {path}\n"
                    "+placeholder\n*** End Patch"
                )
                result = run_patch_guard(patch)
                self.assertEqual(result.returncode, 2, result.stderr)
                self.assertIn("core system binary directories", result.stderr)

    def test_patch_guard_allows_project_paths(self):
        result = run_patch_guard(
            "*** Begin Patch\n*** Add File: generated-test-tool\n"
            "+placeholder\n*** End Patch"
        )
        self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
