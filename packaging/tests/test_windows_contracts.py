"""Non-installing contracts: python -m unittest discover -s packaging/tests."""
from pathlib import Path
import os
import re
import subprocess
import unittest

ROOT = Path(__file__).resolve().parents[2]


def plain_error(value):
    return " ".join(re.sub(r"\x1b\[[0-9;]*m", "", value).replace("|", " ").split())


class WindowsPackaging(unittest.TestCase):
    def test_error_normalization_handles_powershell_wrapping(self):
        self.assertIn("disposable GitHub Actions", plain_error(
            "\x1b[31m    | disposable GitHub\n    | Actions hosted Windows runners.\x1b[0m"))

    def test_installer_ownership(self):
        script = (ROOT / "packaging/windows.iss").read_text()
        for required in ("PrivilegesRequired=lowest", "{localappdata}\\Programs\\LibraPix",
                         "Flags: unchecked", "CloseApplications=no", "LICENSE"):
            self.assertIn(required, script)
        for forbidden in ("[UninstallDelete]", "[InstallDelete]", "[UninstallRun]"):
            self.assertNotIn(forbidden, script)

    def test_build_rejects_unsafe_version_before_compilation(self):
        for version in ("../bad", "1.2", "1.2.3;bad", "01.2.3", "65536.0.0"):
            result = subprocess.run(["pwsh", "-NoProfile", "-File",
                str(ROOT / "packaging/build-windows.ps1"), "-Version", version,
                "-Binary", "missing.exe", "-OutputDirectory", "unused"],
                capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("Invalid version", result.stderr)

    def test_install_verification_refuses_by_default(self):
        result = subprocess.run(["pwsh", "-NoProfile", "-File",
            str(ROOT / "packaging/test-windows.ps1"), "-Version", "0.7.0",
            "-Installer", "missing.exe", "-Portable", "missing.exe"],
            capture_output=True, text=True)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("disposable GitHub Actions", plain_error(result.stderr))

    def test_install_switch_alone_does_not_allow_local_install(self):
        env = dict(os.environ, GITHUB_ACTIONS="false", RUNNER_ENVIRONMENT="self-hosted")
        result = subprocess.run(["pwsh", "-NoProfile", "-File",
            str(ROOT / "packaging/test-windows.ps1"), "-Version", "0.7.0",
            "-Installer", "missing.exe", "-Portable", "missing.exe", "-AllowCiInstall"],
            capture_output=True, text=True, env=env)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("disposable GitHub Actions", plain_error(result.stderr))

    def test_artifact_and_compiler_contract(self):
        script = (ROOT / "packaging/build-windows.ps1").read_text()
        installer = (ROOT / "packaging/windows.iss").read_text()
        self.assertIn("VER < EncodeVer(6,0,0,0)", installer)
        self.assertIn("VER >= EncodeVer(8,0,0,0)", installer)
        self.assertNotIn("VersionInfo.FileMajorPart", script)
        for required in ("SHA256SUMS-windows.txt", "librapix-$Version-windows-setup.exe",
                         "librapix-$Version-windows.exe", "Inno Setup $major/ISCC.exe",
                         "/DAppBinary=$binaryPath", "/DAppVersion=$Version",
                         "/DPackageOutput=$output", "differs from workspace"):
            self.assertIn(required, script)


if __name__ == "__main__":
    unittest.main()
