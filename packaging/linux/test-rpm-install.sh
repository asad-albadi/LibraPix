#!/usr/bin/env bash
# Run as root ONLY in a disposable Fedora CI container.
set -euo pipefail
export LC_ALL=C
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=common.sh
source "$script_dir/common.sh"
[[ $# == 2 ]] || die 'Usage: bash packaging/linux/test-rpm-install.sh OUTPUT_DIRECTORY VERSION'
[[ ${CI:-} == true && $EUID == 0 ]] || die 'Requires disposable root CI container (CI=true)'
validate_version "$2"
check_platform
require_commands dnf rpm xvfb-run dbus-run-session realpath sha256sum
package=$(realpath -e "$1/librapix-$2-linux-x86_64.rpm")
[[ $(rpm -qp --qf '%{NAME} %{VERSION} %{ARCH}' "$package") == "librapix $2 x86_64" ]]
! rpm -q librapix >/dev/null 2>&1 || die 'Refusing to replace an existing installation'
new_workspace
installed=0
log_dir="$PWD/artifacts/packaging/linux"
mkdir -p "$log_dir"
cleanup() {
    local status=$?
    if [[ $installed == 1 ]]; then dnf remove -y librapix || status=1; fi
    [[ ! -f $work/startup.log ]] || cp "$work/startup.log" "$log_dir/rpm-installed.log"
    cleanup_workspace
    return "$status"
}
trap cleanup EXIT
home="$work/home"
mkdir -p "$home/config/librapix" "$home/data/librapix" "$home/cache/librapix" "$home/Pictures"
for dir in config/librapix data/librapix cache/librapix Pictures; do
    printf 'preserved\n' > "$home/$dir/sentinel"
done
(cd "$home" && find . -name sentinel -type f -exec sha256sum {} + | sort > "$work/sentinels")
installed=1
# Resolve real Fedora SONAME/version requirements. Never bypass dependencies.
dnf install -y "$package"
[[ -x /usr/bin/librapix-app && -s /usr/share/applications/librapix.desktop ]]
[[ -s /usr/share/icons/hicolor/256x256/apps/librapix.png && -s /usr/share/doc/librapix/LICENSE ]]
xvfb-run -a dbus-run-session -- bash "$script_dir/smoke.sh" /usr/bin/librapix-app "$work/startup.log" "$home"
dnf remove -y librapix
installed=0
! rpm -q librapix >/dev/null 2>&1
for file in /usr/bin/librapix-app /usr/share/applications/librapix.desktop \
    /usr/share/icons/hicolor/256x256/apps/librapix.png /usr/share/doc/librapix/LICENSE; do
    [[ ! -e $file ]] || die "Owned file remains: $file"
done
(cd "$home" && sha256sum --check --strict "$work/sentinels")
echo 'Fedora RPM install, isolated startup, uninstall and sentinel checks passed.'
