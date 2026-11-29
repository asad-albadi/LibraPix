# ADR 0026: Windows and Linux distribution packaging

- Status: accepted for implementation following maintainer request
- Date: 2026-11-29

## Context

Windows releases currently copy the executable directly. Users need an installer
and Linux users need native and portable choices. PixelCraft provides the
reference distribution model; its Lua/WebP-specific build steps do not apply.

## Decision

Use per-user Inno Setup for Windows with a retained portable executable. Provide
Linux x86-64 AppImage, DEB, RPM and tarball outputs through packaging-only scripts.
Keep app/runtime code and storage paths unchanged. CI validates packages before
release publication and supports artifact-only builds without mutating releases.
No macOS, Android, store publication or architecture expansion is included.

## Alternatives

WiX/MSI adds enterprise deployment complexity not needed for this desktop app.
NSIS is viable but diverges from the requested PixelCraft reference. Portable-only
Windows distribution does not meet the request. Flatpak/Snap require separate
sandbox/runtime integration and distribution work, not just archive generation.

## Consequences

Build tooling grows without new Rust dependencies. Unsigned installers can show
Windows publisher warnings. Native Linux packages depend on the build baseline
and declared system libraries, not a guarantee across all distributions. Installed
and portable apps share existing per-user app data; uninstall never removes it.

## Official references

- https://jrsoftware.org/ishelp/topic_setup_privilegesrequired.htm
- https://jrsoftware.org/ishelp/topic_setup_appid.htm
- https://www.debian.org/doc/debian-policy/ch-controlfields.html
- https://rpm.org/docs/4.20.x/manual/spec.html
- https://docs.appimage.org/packaging-guide/from-source/native-binaries.html
