"""Guard publication policy without requiring a YAML package at build time."""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]


class PublicationTests(unittest.TestCase):
    def test_manual_builds_do_not_publish_or_create_releases(self):
        workflow = (ROOT / ".github/workflows/release.yml").read_text(encoding="utf-8")
        publish = workflow.split("  publish:\n", 1)[1]
        self.assertIn("if: github.event_name == 'release'", publish)
        self.assertIn("needs: [version, windows, linux, rpm-install]", publish)
        self.assertNotIn("--clobber", publish)
        self.assertNotIn("gh release create", workflow)
        self.assertIn('gh release upload "$PACKAGE_VERSION" dist/*', publish)

    def test_excluded_platforms_have_no_jobs(self):
        workflow = (ROOT / ".github/workflows/release.yml").read_text(encoding="utf-8")
        self.assertNotIn("runs-on: macos", workflow)
        self.assertNotIn("android", workflow.lower())
        self.assertIn("if-no-files-found: error", workflow)


if __name__ == "__main__":
    unittest.main()
