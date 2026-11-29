import importlib.util
from pathlib import Path
import unittest

spec = importlib.util.spec_from_file_location("packaging_version", Path(__file__).resolve().parents[1] / "version.py")
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)


class VersionTests(unittest.TestCase):
    manifest = '[package]\nversion = "9.9.9"\n[workspace.package]\nversion = "0.7.0"\nlicense = "MIT"\n[dependencies]\n'

    def test_workspace_version_and_matching_tag(self):
        self.assertEqual(module.package_version(self.manifest), "0.7.0")
        self.assertEqual(module.package_version(self.manifest, "0.7.0"), "0.7.0")

    def test_rejects_mismatch_prefix_and_unsafe_input(self):
        for value in ("0.8.0", "v0.7.0", "../0.7.0", "0.7.0\n"):
            with self.subTest(tag=value), self.assertRaises(ValueError):
                module.package_version(self.manifest, value)

    def test_rejects_invalid_or_nonstable_version(self):
        for value in ("01.7.0", "0.7.0-beta.1", "../evil", "0.7"):
            with self.subTest(version=value), self.assertRaises(ValueError):
                module.package_version(self.manifest.replace('"0.7.0"', f'"{value}"'))
        with self.assertRaises(ValueError):
            module.package_version('[package]\nversion="0.7.0"\n')


if __name__ == "__main__":
    unittest.main()
