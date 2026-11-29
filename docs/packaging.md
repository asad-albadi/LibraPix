# Desktop Packaging

LibraPix's packaging layer builds Windows and Linux x86-64 distributions without
changing application code, storage paths, or source-media handling. ADR 0026
records the decision. The release workflow is `.github/workflows/release.yml`.

## Artifact Matrix

| Platform | Format | Artifact |
| --- | --- | --- |
| Windows x86-64 | Per-user Inno Setup installer | `librapix-VERSION-windows-setup.exe` |
| Windows x86-64 | Standalone executable | `librapix-VERSION-windows.exe` |
| Linux x86-64 | AppImage | `librapix-VERSION-linux.AppImage` |
| Debian/Ubuntu amd64 | DEB | `librapix-VERSION-linux-amd64.deb` |
| Fedora/RPM-family x86-64 | RPM | `librapix-VERSION-linux-x86_64.rpm` |
| Linux x86-64 | Portable archive | `librapix-VERSION-linux-x86_64.tar.gz` |

Each platform includes SHA-256 checksums. No macOS/Android/ARM outputs, Flatpak,
Snap, repository registration, signature, or automatic updater installation are
included. The existing 0.7.0 release is not retroactively replaced by this work.

## Windows Behavior

Setup installs per user under `%LOCALAPPDATA%\Programs\LibraPix`, uses one stable
application identity across upgrades, adds a Start menu entry, and offers an
optional desktop shortcut. It needs no administrator rights. Reinstalling updates
installed files; uninstall removes owned installation files and shortcuts only.
Libraries, media, generated shorts, configuration, SQLite data and cache remain.
Portable and installed copies use the same existing per-user app data by default.

The installer is unsigned; Windows can show publisher/reputation warnings.
ffmpeg/ffprobe remain external tools on PATH. No runtime downloads or silent
changes to PATH/file associations are performed by Setup.

## Build and Verify

Build the application before packaging. Metadata comes from the root workspace
version. `python packaging/version.py --tag X.Y.Z` rejects tag/version mismatch,
unsafe strings, leading v prefixes and non-stable versions. Packaging currently
supports stable X.Y.Z releases only.

The Windows and Linux build/verification scripts document their command-line
interfaces. Windows verification is for disposable CI environments only: it must
not overwrite an existing real-user installation. Logs are retained as diagnostic
Actions artifacts. Linux startup checks use isolated HOME/XDG directories.

Local requirements are Inno Setup and PowerShell for Windows, or the documented
Linux tools from the workflow's dependency-install step. Compiler and packaging
tools are build-time dependencies, not new Rust application dependencies.

## Workflow Semantics

- Manual `workflow_dispatch` defaults to artifact-only builds. Optional `tag`
  must equal Cargo's version. Manual builds never upload to a GitHub Release.
- A published release triggers builds of its tagged commit. Version validation
  runs first. Windows and Linux must both complete successfully before publication.
- Downloadable build artifacts are retained through `actions/upload-artifact`;
  diagnostic logs are separate and excluded from release payloads.
- The publication job uploads only the validated package artifacts. It does not
  create a release, move a tag, or overwrite an existing release asset.
- To test packaging without a release: `gh workflow run release.yml --ref BRANCH`.
  Inspect `gh run list --workflow release.yml`, then download the platform artifacts.

## Validation Boundaries

Structural checks cover native package metadata, architecture, payload and
checksums. Windows checks exercise installation to a path containing spaces,
reinstall, executable startup and uninstall with preserved sentinel data. Linux
checks exercise package extraction and native graphical startup where available.
Successful CI checks are not a claim of compatibility with every distribution,
graphics driver, desktop environment or security policy. Linux binaries use the
Ubuntu 22.04 build baseline and system-provided graphics/window-system libraries.
Native package managers resolve declared dependencies; archives/AppImages still
need compatible host drivers and window-system support.

## Verified Build

[Artifact-only run 46275946185](https://github.com/asad-albadi/LibraPix/actions/runs/46275946185)
validated packaging implementation `aa4a197` on November 29, 2026:

- Windows Server 2022: Inno Setup 6.7.1 compilation, installation into a path
  containing spaces, same-version reinstall, shortcuts/registration, installed
  executable startup, uninstall and preservation of sentinel user files.
- Ubuntu 22.04: all four Linux formats, metadata/payload/checksums, extracted
  AppImage and tarball startup under software-rendered X11, and native DEB
  installation/startup/removal with user-state preservation.
- Fedora 44 container: native RPM dependency resolution, installation, X11
  startup, removal and user-state preservation.
- Both platform jobs: formatting, workspace check, strict Clippy, workspace tests
  and 17 packaging contract tests.

This does not verify an older-to-newer-version upgrade, interactive GUI behavior,
Wayland, hardware graphics, mounted-FUSE AppImage startup or every Linux distro.
Packages are unsigned x86-64 builds. Manual-run artifacts are test downloads;
the existing published 0.7.0 release was not modified.
