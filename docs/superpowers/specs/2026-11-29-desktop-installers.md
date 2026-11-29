# Windows and Linux distribution packages

## Scope

Match PixelCraft's desktop distribution model without copying its app/runtime
implementation: Windows per-user Inno Setup installer and portable executable;
Linux x86-64 AppImage, Debian package, RPM, and portable tarball. Exclude macOS,
Android, ARM, Flatpak/Snap stores, signing, auto-update installation, and bundled
ffmpeg/ffprobe. Do not bump versions or publish a release without owner request.

## Safety and behavior

- Windows installs to LocalAppData/Programs/LibraPix without elevation. Stable
  AppId and install path support upgrades; Start menu shortcut and optional
  desktop shortcut; uninstall removes only owned install files/shortcuts.
- Never modify existing app data, SQLite/config/cache, source media, or shorts.
  Do not add wildcard uninstall cleanup of user directories.
- Linux native packages install executable, desktop entry, icon, and license;
  uninstall preserves user data. Declare linked/runtime dependencies from actual
  app requirements, not PixelCraft-specific Lua/WebP libraries.
- Build metadata comes from workspace Cargo version. Reject unsafe versions and
  tag/version mismatch. Installer and packages must contain the expected binary.
- Artifact-only manual workflow dispatch is the default; publishing is only for
  an actual release event and its validated tag. No manual build may silently
  replace artifacts on an existing release.
- Upload named build artifacts and SHA-256 manifests for both platforms. Publish
  release assets only after both platform build/validation jobs succeed.

## Validation

Test Windows silent install in a disposable path with spaces, reinstall/upgrade
identity, shortcuts/registration, executable launch, uninstall and sentinel
preservation. Validate DEB/RPM metadata and payload, tar paths and launcher,
AppImage startup, and package binary startup in isolated HOME/XDG dirs on Linux.
Use native display via Xvfb where practical; never claim every distro/driver is
validated. Run serial Rust fmt/check/strict Clippy/test before completion.
