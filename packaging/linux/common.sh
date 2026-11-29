#!/usr/bin/env bash
# Shared, Linux-only packaging guards. No operations on the real user's HOME.
die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
validate_version() {
    # Stable releases only: maps losslessly to both Debian and RPM versions.
    [[ $1 != *$'\n'* && $1 != *$'\r'* ]] || die 'Version contains a newline'
    [[ $1 =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || die "Expected stable SemVer X.Y.Z: $1"
}
require_commands() {
    local command
    for command in "$@"; do command -v "$command" >/dev/null || die "Missing command: $command"; done
}
new_workspace() {
    temp_root=$(realpath -e "${TMPDIR:-/tmp}")
    work=$(mktemp -d "$temp_root/librapix-packaging.XXXXXXXX")
    [[ $(realpath -e "$work") == "$temp_root"/librapix-packaging.* ]] || die 'Unsafe temporary workspace'
}
cleanup_workspace() {
    if [[ -n ${work:-} && -d $work && $(realpath -e "$work") == "$temp_root"/librapix-packaging.* ]]; then
        rm -rf -- "$work"
    fi
}
check_platform() {
    [[ $(uname -s) == Linux && $(uname -m) == x86_64 ]] || die 'Requires Linux x86_64 (Ubuntu 22.04 build baseline)'
}
