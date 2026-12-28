import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]
HOOKS_DIR = PROJECT_DIR / "home/hooks"


def run_write_hook(hook_name, file_path, content):
    payload = {
        "tool_name": "Write",
        "cwd": str(file_path.parents[1]),
        "tool_input": {"file_path": str(file_path), "content": content},
    }
    return subprocess.run(
        ["bash", str(HOOKS_DIR / hook_name)],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
    )


def run_apply_patch_policy(root, file_path, content):
    patch = (
        "*** Begin Patch\n*** Add File: "
        + file_path
        + "\n+"
        + content.rstrip("\n")
        + "\n*** End Patch"
    )
    payload = {"cwd": str(root), "tool_input": {"command": patch}}
    return subprocess.run(
        [sys.executable, str(PROJECT_DIR / "home/apply-patch-policy.py")],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
    )


def run_bash_content_scan(root, file_path, content, redirect_before=False):
    if redirect_before:
        command = (
            "cat > "
            + file_path
            + " <<'CODEX_TEST_EOF'\n"
            + content.rstrip("\n")
            + "\nCODEX_TEST_EOF"
        )
    else:
        command = (
            "cat <<'CODEX_TEST_EOF' > "
            + file_path
            + "\n"
            + content.rstrip("\n")
            + "\nCODEX_TEST_EOF"
        )
    payload = {
        "tool_name": "Bash",
        "cwd": str(root),
        "tool_input": {"command": command},
    }
    return subprocess.run(
        ["bash", str(HOOKS_DIR / "bash-content-scan.sh")],
        input=json.dumps(payload),
        capture_output=True,
        text=True,
        check=False,
    )


class StaticVendorHookTests(unittest.TestCase):
    def test_forbidden_file_hook_allows_only_static_vendor_exceptions(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            allowed = (
                root / "src/server/static/vendor/library/index.js",
                root / "src/server/static/vendor/vendor/nested.js",
                root / "src/vendor/library/src/lib.rs",
            )
            forbidden = (
                root / "vendor/library/index.js",
                root / "static/vendor/library/index.js",
            )

            for path in allowed:
                with self.subTest(path=path):
                    result = run_write_hook(
                        "no-forbidden-files.sh", path, "export const value = 1;\n"
                    )
                    self.assertEqual(result.returncode, 0, result.stderr)

            for path in forbidden:
                with self.subTest(path=path):
                    result = run_write_hook(
                        "no-forbidden-files.sh", path, "export const value = 1;\n"
                    )
                    self.assertEqual(result.returncode, 2, result.stderr)
                    self.assertIn("vendor/ directory is forbidden", result.stdout)

    def test_comment_placement_hook_skips_static_vendor_files(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            content = 'const value = "x"; // third-party note\n'
            allowed = (
                root / "src/server/static/vendor/library/index.js",
                root / "src/vendor/library/src/lib.rs",
            )
            forbidden = root / "src/index.js"
            other_vendor = root / "static/vendor/library/index.js"

            for allowed_path in allowed:
                with self.subTest(path=allowed_path):
                    allowed_result = run_write_hook(
                        "comment-placement-guard.sh", allowed_path, content
                    )
                    self.assertEqual(allowed_result.returncode, 0, allowed_result.stderr)

            forbidden_result = run_write_hook(
                "comment-placement-guard.sh", forbidden, content
            )
            self.assertEqual(forbidden_result.returncode, 2, forbidden_result.stderr)
            self.assertIn("inline comment", forbidden_result.stdout)

            other_vendor_result = run_write_hook(
                "comment-placement-guard.sh", other_vendor, content
            )
            self.assertEqual(
                other_vendor_result.returncode, 2, other_vendor_result.stderr
            )

    def test_marker_hook_skips_server_static_vendor_files(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            marker = "# " + "TO" + "DO" + ": third-party note\n"
            allowed = (
                root / "src/server/static/vendor/library/module.py",
                root / "src/vendor/library/src/module.rs",
            )
            forbidden = root / "src/module.py"
            other_vendor = root / "static/vendor/library/module.py"

            for allowed_path in allowed:
                with self.subTest(path=allowed_path):
                    allowed_result = run_write_hook("no-todo-comments.sh", allowed_path, marker)
                    self.assertEqual(allowed_result.returncode, 0, allowed_result.stderr)

            forbidden_result = run_write_hook(
                "no-todo-comments.sh", forbidden, marker
            )
            self.assertEqual(forbidden_result.returncode, 2, forbidden_result.stderr)
            self.assertIn("marker", forbidden_result.stdout)

            other_vendor_result = run_write_hook(
                "no-todo-comments.sh", other_vendor, marker
            )
            self.assertEqual(
                other_vendor_result.returncode, 2, other_vendor_result.stderr
            )

    def test_attribution_hook_allows_vendor_source_only(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            attribution = "Generated " + "by " + "Codex\n"
            allowed = (
                root / "src/vendor/library/src/lib.rs",
                root / "src/server/static/vendor/library/index.js",
            )
            forbidden = root / "src/library/src/lib.rs"

            for allowed_path in allowed:
                with self.subTest(path=allowed_path):
                    allowed_result = run_write_hook(
                        "no-ai-attribution.sh", allowed_path, attribution
                    )
                    self.assertEqual(
                        allowed_result.returncode, 0, allowed_result.stderr
                    )

            forbidden_result = run_write_hook(
                "no-ai-attribution.sh", forbidden, attribution
            )
            self.assertEqual(forbidden_result.returncode, 2, forbidden_result.stderr)
            self.assertIn("AI attribution phrase", forbidden_result.stdout)

    def test_apply_patch_policy_allows_vendor_attribution_but_keeps_secret_scan(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            attribution = "Generated " + "by " + "Codex\n"

            vendor_result = run_apply_patch_policy(
                root, "src/vendor/library/src/lib.rs", attribution
            )
            self.assertEqual(vendor_result.returncode, 0, vendor_result.stderr)

            secret = "AKIA" + "ABCDEFGHIJKLMNOP"
            secret_result = run_apply_patch_policy(
                root, "src/vendor/library/src/credentials.rs", secret
            )
            self.assertEqual(secret_result.returncode, 2, secret_result.stderr)
            self.assertIn("secret", secret_result.stdout.lower())

    def test_bash_content_scan_allows_vendor_attribution_but_keeps_secret_scan(self):
        with tempfile.TemporaryDirectory() as temp_root:
            root = Path(temp_root)
            attribution = "Generated " + "by " + "Codex\n"

            vendor_paths = (
                "src/vendor/library/src/lib.rs",
                "src/server/static/vendor/library/index.js",
            )
            for path in vendor_paths:
                for redirect_before in (False, True):
                    with self.subTest(path=path, redirect_before=redirect_before):
                        vendor_result = run_bash_content_scan(
                            root, path, attribution, redirect_before
                        )
                        self.assertEqual(
                            vendor_result.returncode, 0, vendor_result.stderr
                        )

            regular_result = run_bash_content_scan(
                root, "src/library/src/lib.rs", attribution, redirect_before=True
            )
            self.assertEqual(regular_result.returncode, 2, regular_result.stderr)
            self.assertIn("AI-attribution", regular_result.stdout)

            secret = "AKIA" + "ABCDEFGHIJKLMNOP"
            secret_result = run_bash_content_scan(
                root,
                "src/vendor/library/src/credentials.rs",
                secret,
                redirect_before=True,
            )
            self.assertEqual(secret_result.returncode, 2, secret_result.stderr)
            self.assertIn("secret", secret_result.stdout.lower())


if __name__ == "__main__":
    unittest.main()
