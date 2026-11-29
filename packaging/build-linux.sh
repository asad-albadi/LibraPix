#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=linux/common.sh
source "$script_dir/linux/common.sh"
[[ $# == 3 ]] || die 'Usage: bash packaging/build-linux.sh RELEASE_BINARY OUTPUT_DIRECTORY VERSION'
validate_version "$3"
check_platform
require_commands realpath readelf dpkg-shlibdeps dpkg-deb rpmbuild curl sha256sum desktop-file-validate patchelf tar
repo=$(dirname "$script_dir")
binary=$(realpath -e "$1")
version=$3
[[ -f $binary && -x $binary ]] || die 'Release binary must be executable'
readelf -h "$binary" | grep -q 'Advanced Micro Devices X86-64' || die 'Expected x86_64 ELF binary'
workspace_version=$(sed -n '/^\[workspace.package\]/,/^\[/s/^version = "\([^"]*\)"/\1/p' "$repo/Cargo.toml")
[[ $version == "$workspace_version" ]] || die "Version differs from workspace: $workspace_version"
mkdir -p -- "$2"
output=$(realpath -e "$2")
new_workspace
trap cleanup_workspace EXIT
payload="$work/native"
install -Dm755 "$binary" "$payload/usr/bin/librapix-app"
install -Dm644 "$script_dir/librapix.desktop" "$payload/usr/share/applications/librapix.desktop"
install -Dm644 "$repo/assets/logo/index/icon-256.png" "$payload/usr/share/icons/hicolor/256x256/apps/librapix.png"
install -Dm644 "$repo/LICENSE" "$payload/usr/share/doc/librapix/LICENSE"
desktop-file-validate "$payload/usr/share/applications/librapix.desktop"

# dpkg-shlibdeps uses the build host's installed symbols/shlibs metadata.
mkdir -p "$work/debian"
printf 'Source: librapix\nSection: graphics\nPriority: optional\nMaintainer: LibraPix contributors <librapix@users.noreply.github.com>\n\nPackage: librapix\nArchitecture: amd64\nDescription: Local media gallery\n' > "$work/debian/control"
linked=$(cd "$work" && dpkg-shlibdeps -O -e"$binary" | sed -n 's/^shlibs:Depends=//p')
[[ -n $linked ]] || die 'No ELF dependencies generated'
mkdir "$payload/DEBIAN"
cat > "$payload/DEBIAN/control" <<EOF
Package: librapix
Version: $version
Architecture: amd64
Maintainer: LibraPix contributors <librapix@users.noreply.github.com>
Section: graphics
Priority: optional
Homepage: https://github.com/asad-albadi/LibraPix
Depends: $linked, libx11-6, libxcursor1, libxi6, libxrandr2, libxrender1, libxcb1, libxcb-shape0, libxcb-xfixes0, libxkbcommon0, libxkbcommon-x11-0, libwayland-client0, libwayland-cursor0, libwayland-egl1, libegl1, libgl1, xdg-utils, xdg-desktop-portal
Recommends: xdg-desktop-portal-gtk
Suggests: ffmpeg
Description: Non-destructive local screenshots and recordings gallery
 Built on Ubuntu 22.04 (glibc 2.35 baseline). Requires host graphics drivers.
 ffmpeg and ffprobe are external optional prerequisites for video workflows.
EOF
deb="librapix-$version-linux-amd64.deb"
dpkg-deb --root-owner-group --build "$payload" "$work/$deb"

# Keep automatic SONAME/symbol requirements; do not translate Ubuntu package
# names into RPM requirements or copy the build host's libstdc++ into packages.
rpm="librapix-$version-linux-x86_64.rpm"
rpmbuild -bb --define "_topdir $work/rpm" --define "_build_id_links none" \
    --define '__strip /bin/true' \
    --define "package_version $version" --define "payload $payload" \
    "$script_dir/linux/librapix.spec"
cp "$work/rpm/RPMS/x86_64/librapix-$version-1.x86_64.rpm" "$work/$rpm"

fetch_tool() {
    local url=$1 digest=$2 destination=$3
    curl --fail --location --retry 3 --proto '=https' "$url" -o "$destination"
    printf '%s  %s\n' "$digest" "$destination" | sha256sum --check --strict
    chmod 755 "$destination"
}
# Pinned release and GitHub asset SHA-256. Update together after review.
fetch_tool 'https://github.com/linuxdeploy/linuxdeploy/releases/download/1-alpha-20251107-1/linuxdeploy-x86_64.AppImage' \
    c20cd71e3a4e3b80c3483cef793cda3f4e990aca14014d23c544ca3ce1270b4d "$work/linuxdeploy"
fetch_tool 'https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage' \
    ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0 "$work/appimagetool"
# Prevent appimagetool from silently downloading a changing runtime. A changed
# upstream asset fails closed until its new checksum is deliberately reviewed.
fetch_tool 'https://github.com/AppImage/type2-runtime/releases/download/continuous/runtime-x86_64' \
    617aa77314d57c8b8e4fae9c3f0b35af7b30d5529cb69e98f64f92510ed98a46 "$work/runtime"
appdir="$work/LibraPix"
mkdir "$appdir"
cp -a "$payload/usr" "$appdir/"
# linuxdeploy's built-in exclusion list protects glibc and graphics libraries;
# explicitly exclude Wayland too, including transitive dlopen integrations.
APPIMAGE_EXTRACT_AND_RUN=1 "$work/linuxdeploy" --appdir "$appdir" \
    --executable "$appdir/usr/bin/librapix-app" \
    --desktop-file "$script_dir/librapix.desktop" \
    --icon-file "$appdir/usr/share/icons/hicolor/256x256/apps/librapix.png" \
    --exclude-library 'libwayland-*' --exclude-library 'libEGL*' \
    --exclude-library 'libGL*' --exclude-library 'libvulkan*' --exclude-library 'libdrm*'
install -m755 "$script_dir/linux/AppRun" "$appdir/AppRun"
cp "$appdir/usr/share/icons/hicolor/256x256/apps/librapix.png" "$appdir/.DirIcon"
appimage="librapix-$version-linux.AppImage"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$work/appimagetool" --runtime-file "$work/runtime" "$appdir" "$work/$appimage"
tarball="librapix-$version-linux-x86_64.tar.gz"
tar -C "$work" -czf "$work/$tarball" LibraPix
for artifact in "$appimage" "$deb" "$rpm" "$tarball"; do
    install -m644 "$work/$artifact" "$output/$artifact"
done
chmod 755 "$output/$appimage"
(cd "$output" && sha256sum "$appimage" "$deb" "$rpm" "$tarball" > SHA256SUMS-linux.txt)
printf 'Packaged Linux %s in %s\n' "$version" "$output"
