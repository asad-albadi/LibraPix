#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=linux/common.sh
source "$script_dir/linux/common.sh"
[[ $# == 2 ]] || die 'Usage: bash packaging/test-linux.sh OUTPUT_DIRECTORY VERSION'
validate_version "$2"
check_platform
require_commands realpath dpkg-deb rpm rpm2cpio cpio tar sha256sum readelf desktop-file-validate xvfb-run dbus-run-session python3
output=$(realpath -e "$1")
version=$2
new_workspace
native_manager=''
log_dir="$PWD/artifacts/packaging/linux"
mkdir -p "$log_dir"
cleanup_tests() {
    local status=$?
    if [[ $native_manager == apt ]]; then sudo apt-get remove -y librapix || status=1; fi
    if [[ $native_manager == dnf ]]; then sudo dnf remove -y librapix || status=1; fi
    local log
    for log in "$work"/*.log; do
        [[ ! -f $log ]] || cp "$log" "$log_dir/"
    done
    cleanup_workspace
    return "$status"
}
trap cleanup_tests EXIT
deb="$output/librapix-$version-linux-amd64.deb"
rpm="$output/librapix-$version-linux-x86_64.rpm"
tarball="$output/librapix-$version-linux-x86_64.tar.gz"
appimage="$output/librapix-$version-linux.AppImage"
# Require exactly the four intended manifest entries, not arbitrary paths.
printf '%s\n' "librapix-$version-linux.AppImage" "librapix-$version-linux-amd64.deb" \
    "librapix-$version-linux-x86_64.rpm" "librapix-$version-linux-x86_64.tar.gz" | sort > "$work/expected"
awk '{print $2}' "$output/SHA256SUMS-linux.txt" | sort > "$work/actual"
cmp "$work/expected" "$work/actual"
(cd "$output" && sha256sum --check --strict SHA256SUMS-linux.txt)
[[ $(dpkg-deb -f "$deb" Package) == librapix ]]
[[ $(dpkg-deb -f "$deb" Version) == "$version" ]]
[[ $(dpkg-deb -f "$deb" Architecture) == amd64 ]]
[[ $(rpm -qp --qf '%{NAME} %{VERSION} %{ARCH}' "$rpm") == "librapix $version x86_64" ]]
dpkg-deb -f "$deb" Depends | grep -q 'libc6 (>= '
rpm -qp --requires "$rpm" > "$work/rpm-requires"
grep -q 'libc.so.6(GLIBC_' "$work/rpm-requires"
if grep -Ei 'ubuntu|libstdcxx|libstdc\+\+6' "$work/rpm-requires"; then die 'Distribution-specific RPM dependency'; fi
# No maintainer scripts are needed: uninstall must not touch user data.
mkdir "$work/control"
dpkg-deb -e "$deb" "$work/control"
for hook in preinst postinst prerm postrm; do [[ ! -e $work/control/$hook ]]; done
[[ -z $(rpm -qp --scripts "$rpm") ]]
mkdir "$work/deb" "$work/rpm" "$work/tar" "$work/appimage"
dpkg-deb -x "$deb" "$work/deb"
# Reject unsafe archive member names and links before extracting portable data.
python3 "$script_dir/tests/linux-archive.py" "$tarball"
tar -xzf "$tarball" -C "$work/tar" --no-same-owner
(cd "$work/rpm" && rpm2cpio "$rpm" | cpio --extract --make-directories --no-absolute-filenames)
(cd "$work/appimage" && "$appimage" --appimage-extract > /dev/null)
printf '%s\n' usr/bin/librapix-app usr/share/applications/librapix.desktop \
    usr/share/icons/hicolor/256x256/apps/librapix.png usr/share/doc/librapix/LICENSE | sort > "$work/native-files"
for format in deb rpm; do
    find "$work/$format" -type f -printf '%P\n' | sort > "$work/files"
    cmp "$work/native-files" "$work/files"
    desktop-file-validate "$work/$format/usr/share/applications/librapix.desktop"
    readelf -h "$work/$format/usr/bin/librapix-app" | grep -q 'Advanced Micro Devices X86-64'
done
cmp "$work/deb/usr/bin/librapix-app" "$work/rpm/usr/bin/librapix-app"
for portable in "$work/tar/LibraPix" "$work/appimage/squashfs-root"; do
    [[ -x $portable/AppRun && -x $portable/usr/bin/librapix-app ]]
    [[ -s $portable/librapix.desktop && -s $portable/librapix.png && -s $portable/.DirIcon ]]
    [[ -s $portable/usr/share/doc/librapix/LICENSE ]]
    desktop-file-validate "$portable/librapix.desktop"
    if find "$portable" \( -name 'libwayland-*' -o -name 'libc.so*' -o -name 'ld-linux*' \
        -o -name 'libEGL*' -o -name 'libGL*' -o -name 'libvulkan*' -o -name 'libdrm*' \
        -o -name '*_dri.so' \) | grep .; then die 'Host runtime or graphics library bundled'; fi
done
diff -r "$work/tar/LibraPix" "$work/appimage/squashfs-root"
index=0
for executable in "$work/deb/usr/bin/librapix-app" "$work/rpm/usr/bin/librapix-app" \
    "$work/tar/LibraPix/AppRun" "$work/appimage/squashfs-root/AppRun"; do
    index=$((index + 1))
    xvfb-run -a dbus-run-session -- bash "$script_dir/linux/smoke.sh" \
        "$executable" "$work/smoke-$index.log" "$work/home-$index"
done
# Explicit opt-in only on a disposable CI machine. Refuse to replace an existing
# installation. No --nodeps: a broken dependency declaration must fail the test.
if [[ ${LIBRAPIX_TEST_NATIVE:-0} == 1 ]]; then
    [[ ${CI:-} == true ]] || die 'Native install tests require CI=true on a disposable runner'
    sentinel="$work/sentinel-home/.local/share/librapix/sentinel"
    mkdir -p "$(dirname "$sentinel")"
    printf 'preserve-user-state\n' > "$sentinel"
    if command -v dpkg-query >/dev/null; then
        ! dpkg-query -W -f='${Status}' librapix 2>/dev/null | grep -q 'install ok installed' || die 'librapix already installed'
        native_manager=apt
        sudo apt-get install -y "$deb"
        xvfb-run -a dbus-run-session -- bash "$script_dir/linux/smoke.sh" /usr/bin/librapix-app "$work/installed.log" "$work/sentinel-home"
        sudo apt-get remove -y librapix
        native_manager=''
    elif command -v dnf >/dev/null; then
        ! rpm -q librapix >/dev/null 2>&1 || die 'librapix already installed'
        native_manager=dnf
        sudo dnf install -y "$rpm"
        xvfb-run -a dbus-run-session -- bash "$script_dir/linux/smoke.sh" /usr/bin/librapix-app "$work/installed.log" "$work/sentinel-home"
        sudo dnf remove -y librapix
        native_manager=''
    else
        die 'No supported native package manager'
    fi
    [[ $(cat "$sentinel") == preserve-user-state ]]
    [[ ! -e /usr/bin/librapix-app && ! -e /usr/share/applications/librapix.desktop ]]
else
    echo 'Native install/uninstall skipped (set LIBRAPIX_TEST_NATIVE=1 on disposable CI).'
fi
echo 'Linux metadata, payload, checksums, and isolated startup checks passed.'
