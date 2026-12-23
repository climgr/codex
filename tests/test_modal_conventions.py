import tomllib
import unittest
from pathlib import Path


PROJECT_DIR = Path(__file__).resolve().parents[1]


class ModalConventionTests(unittest.TestCase):
    def test_auth_builders_use_shared_modal_parts(self):
        for filename in ("go_auth_builder.toml", "rust_auth_builder.toml"):
            with self.subTest(filename=filename):
                path = PROJECT_DIR / "home/agents" / filename
                instructions = tomllib.loads(path.read_text())["developer_instructions"]
                self.assertIn('class="modal"', instructions)
                for part in ("modal-header", "modal-body", "modal-actions"):
                    self.assertIn(f'class="{part}"', instructions)


if __name__ == "__main__":
    unittest.main()
