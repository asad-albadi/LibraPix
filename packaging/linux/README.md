# Linux packaging

Build on Ubuntu 22.04 x86_64 with the workspace's stable Rust toolchain. The
binary must already exist; packaging never builds Rust, installs tools, publishes
a release, or accesses a user's media/config directories. Stable `X.Y.Z` versions
only; the supplied version must match `[workspace.package].version`.

```sh
bash packaging/build-linux.sh target/x86_64-unknown-linux-gnu/release/librapix-app dist/linux 0.7.0
bash packaging/test-linux.sh dist/linux 0.7.0
# Disposable GitHub Actions Ubuntu runner only:
CI=true LIBRAPIX_TEST_NATIVE=1 bash packaging/test-linux.sh dist/linux 0.7.0
# Disposable root Fedora 44 container only, no Debian tools required:
CI=true bash packaging/linux/test-rpm-install.sh dist/linux 0.7.0
python3 -m unittest discover -s packaging/tests -v
```

Outputs (replace VERSION):

- `librapix-VERSION-linux.AppImage`
- `librapix-VERSION-linux-amd64.deb`
- `librapix-VERSION-linux-x86_64.rpm`
- `librapix-VERSION-linux-x86_64.tar.gz`
- `SHA256SUMS-linux.txt` (only those four files)

Ubuntu build/test tools: `build-essential pkg-config libssl-dev dpkg-dev rpm cpio
desktop-file-utils patchelf file binutils curl tar python3 xvfb xauth dbus-x11`.
Host runtime/software-rendering packages: `libgl1-mesa-dri libegl1-mesa libgl1
libxkbcommon0 libxkbcommon-x11-0 libwayland-client0 libwayland-cursor0
libwayland-egl1 libx11-6 libxcursor1 libxi6 libxrandr2 libxrender1 libxcb1
libxcb-shape0 libxcb-xfixes0 xdg-utils xdg-desktop-portal xdg-desktop-portal-gtk`.
`libfuse2` is useful for mounted AppImages, but extraction tests do not need FUSE.
`shellcheck` is recommended for linting.

Fedora container test tools: `bash coreutils findutils grep rpm dnf
xorg-x11-server-Xvfb xorg-x11-xauth dbus-daemon mesa-dri-drivers`.
`dnf install` resolves the RPM's real runtime dependencies; no `--nodeps` is used.

Native packages contain only `/usr/bin/librapix-app`, the desktop entry, icon,
and MIT license. ELF dependencies are generated, with explicit dependencies for
runtime-loaded X11/Wayland/EGL/xkb libraries and desktop portals. RPM's `__strip`
is `/bin/true` because Cargo already strips the executable; this preserves exact
payload identity without disabling automatic dependency generation. The glibc
2.35 build baseline does not support older RPM distributions such as EL8/EL9.

Portable artifacts share one linuxdeploy AppDir. Run the extracted tarball via
`LibraPix/AppRun`; it selects the private library directory. Host glibc, Wayland,
graphics drivers/EGL/GL/Vulkan remain system-provided, not bundled. ffmpeg and
ffprobe remain external optional tools for video features.

Tool URLs and SHA-256s are pinned in `build-linux.sh`, including appimagetool's
runtime. The runtime's upstream `continuous` URL is mutable: a change fails closed
at checksum verification, rather than silently consuming an unreviewed runtime.
Update URL/digest pairs together after checking upstream release assets.

Tests validate metadata, checksums, exact native payloads, archive paths/links,
portable equivalence, prohibited bundled libraries, and four isolated startups.
The AppImage is extracted and its AppRun launched, avoiding FUSE in CI. This
does not validate FUSE mounting/desktop integration. Each startup requires the
owned process to remain alive for eight seconds and checks stderr for fatal
startup diagnostics, then terminates/reaps that PID. This is not an interactive,
hardware-driver, Wayland, video-generation or all-distributions compatibility
claim. Logs survive failures under `artifacts/packaging/linux/`.

Native tests refuse existing installations and require disposable CI. They
install with the native dependency resolver, launch in private HOME/XDG paths,
uninstall, and check sentinel preservation. Temporary workspaces are canonicalized
under TMPDIR and removed only after validating that boundary. Existing source
media and application state are never used.

## Official references

- https://github.com/linuxdeploy/linuxdeploy
- https://github.com/linuxdeploy/linuxdeploy/releases/tag/1-alpha-20251107-1
- https://github.com/AppImage/appimagetool/releases/tag/1.9.1
- https://docs.appimage.org/reference/appdir.html
- https://manpages.debian.org/bookworm/dpkg-dev/dpkg-shlibdeps.1.en.html
- https://rpm.org/docs/4.20.x/manual/dependency_generators.html
- https://github.com/rpm-software-management/rpm/blob/rpm-4.17.0-release/scripts/brp-strip
- https://packages.fedoraproject.org/pkgs/xorg-x11-server/xorg-x11-server-Xvfb/
