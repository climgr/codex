import re
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]


class DockerRunGuardConventionTests(unittest.TestCase):
    def test_shared_makefile_pattern_defines_guard_and_run_labels(self):
        text = (PROJECT_DIR / "home/memory/makefile_conventions.md").read_text()
        self.assertIn("define DOCKER_GUARD", text)
        self.assertIn("export DOCKER_GUARD", text)
        self.assertIn("exit 75", text)
        self.assertIn("--label owner=$(DOCKER_PROJECT_NAME)", text)
        self.assertIn("--label deadline=", text)
        self.assertIn("--label run=$(DOCKER_RUN_ID)", text)

    def test_language_patterns_guard_each_toolchain_run(self):
        for language in ("go", "rust"):
            with self.subTest(language=language):
                text = (PROJECT_DIR / f"home/memory/{language}_conventions.md").read_text()
                runs = re.findall(
                    r"^.*(?:GO_DOCKER|RUST_DOCKER|@sh -c).*docker run.*$",
                    text,
                    re.MULTILINE,
                )
                guarded = [line for line in runs if "DOCKER_GUARD" in line]
                self.assertGreaterEqual(len(guarded), 2)
                self.assertEqual(len(runs), len(guarded))
                self.assertEqual(text.count("--label owner=$(DOCKER_PROJECT_NAME)"), len(runs))
                self.assertEqual(text.count("--label deadline="), len(runs))
                self.assertEqual(text.count("--label run=$(DOCKER_RUN_ID)"), len(runs))


if __name__ == "__main__":
    unittest.main()
