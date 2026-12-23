import tomllib
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]


class AuthBuilderConventionTests(unittest.TestCase):
    def test_csrf_failures_use_the_shared_error_contract(self):
        for filename in ("go_auth_builder.toml", "rust_auth_builder.toml"):
            with self.subTest(filename=filename):
                path = PROJECT_DIR / "home/agents" / filename
                instructions = tomllib.loads(path.read_text())["developer_instructions"]
                self.assertIn("CSRF_FAILED", instructions)
                self.assertIn("CSRF token validation failed", instructions)
                self.assertNotIn("CSRF_INVALID", instructions)
                self.assertNotIn("Invalid or missing CSRF token", instructions)
                if filename == "rust_auth_builder.toml":
                    self.assertEqual(instructions.count("return csrf_failed();"), 3)
                    self.assertEqual(instructions.count("fn csrf_failed() -> Response"), 1)


if __name__ == "__main__":
    unittest.main()
