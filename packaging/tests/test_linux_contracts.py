"""Linux packaging contracts; run on Windows too without pretending to build ELF."""
import importlib.util
import io
import os
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import unittest

PACKAGING = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("linux_archive", PACKAGING / "tests/linux-archive.py")
ARCHIVE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ARCHIVE)
BASH = shutil.which("bash") or ("C:/Program Files/Git/bin/bash.exe" if Path("C:/Program Files/Git/bin/bash.exe").exists() else None)


class LinuxContracts(unittest.TestCase):
    def test_shell_syntax_and_lf(self):
        scripts = [PACKAGING / "build-linux.sh", PACKAGING / "test-linux.sh", *sorted((PACKAGING / "linux").glob("*.sh")), PACKAGING / "linux/AppRun"]
        for script in scripts:
            with self.subTest(script=script.name):
                self.assertNotIn(b"\r", script.read_bytes())
                if BASH:
                    subprocess.run([BASH, "-n", str(script)], check=True)

    @unittest.skipUnless(BASH, "Bash unavailable")
    def test_version_guard(self):
        for version in ["0.7.0", "1.2.3", "12.34.56", "../1.2.3", "v1.2.3", "01.2.3", "1.2", "1.2.3\n", "1.2.3;touch bad", "1.2.3-beta"]:
            result = subprocess.run([BASH, "-c", 'source packaging/linux/common.sh; validate_version "$TEST_VERSION"'], cwd=PACKAGING.parent, env={**os.environ, "TEST_VERSION": version}, capture_output=True)
            with self.subTest(version=version):
                self.assertEqual(result.returncode == 0, version in ["0.7.0", "1.2.3", "12.34.56"])

    def test_native_packages_use_elf_dependencies(self):
        build = (PACKAGING / "build-linux.sh").read_text()
        rpm = (PACKAGING / "linux/librapix.spec").read_text()
        self.assertIn("dpkg-shlibdeps -O", build)
        self.assertNotIn("AutoReqProv: no", rpm)
        self.assertNotIn("AutoReq: no", rpm)
        for dependency in ["libwayland-client", "libxkbcommon", "libEGL", "xdg-desktop-portal"]:
            self.assertIn(dependency, rpm)
        self.assertNotIn("%post", rpm)
        self.assertNotIn("%preun", rpm)

    def test_downloads_and_output_contract(self):
        build = (PACKAGING / "build-linux.sh").read_text()
        for suffix in ["linux.AppImage", "linux-amd64.deb", "linux-x86_64.rpm", "linux-x86_64.tar.gz"]:
            self.assertIn(f"librapix-$version-{suffix}", build)
        self.assertIn("SHA256SUMS-linux.txt", build)
        self.assertIn("sha256sum --check --strict", build)
        self.assertIn('--runtime-file "$work/runtime"', build)
        self.assertIn('[[ $version == "$workspace_version" ]]', build)

    def test_native_lifecycle_and_diagnostic_contract(self):
        for script in [PACKAGING / "test-linux.sh", PACKAGING / "linux/test-rpm-install.sh"]:
            source = script.read_text()
            self.assertIn("artifacts/packaging/linux", source)
            self.assertIn("trap cleanup", source)
            self.assertIn("sentinel", source)
            self.assertIn("smoke.sh", source)
        rpm_test = (PACKAGING / "linux/test-rpm-install.sh").read_text()
        self.assertNotIn("dpkg", rpm_test)
        self.assertIn('dnf install -y "$package"', rpm_test)
        self.assertIn("dnf remove -y librapix", rpm_test)
        self.assertIn("__strip /bin/true", (PACKAGING / "build-linux.sh").read_text())

    def test_archive_safety(self):
        with tempfile.TemporaryDirectory() as temp:
            path = Path(temp) / "app.tar.gz"
            for name, target, valid in [("LibraPix/AppRun", None, True), ("LibraPix/icon.png", "usr/icon.png", True), ("../bad", None, False), ("LibraPix/../bad", None, False), ("LibraPix/escape", "/etc/passwd", False), ("LibraPix/escape", "../../outside", False)]:
                with tarfile.open(path, "w:gz") as archive:
                    entry = tarfile.TarInfo(name)
                    if target:
                        entry.type = tarfile.SYMTYPE
                        entry.linkname = target
                        archive.addfile(entry)
                    else:
                        entry.size = 1
                        archive.addfile(entry, io.BytesIO(b"x"))
                with self.subTest(name=name, target=target):
                    if valid:
                        ARCHIVE.validate(path)
                    else:
                        with self.assertRaises(ValueError):
                            ARCHIVE.validate(path)


if __name__ == "__main__":
    unittest.main()
