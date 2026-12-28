#!/usr/bin/env bash
# Debian support: family detection, shared package map, contrib enabling.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

detect() {
	DWM_TEST_MODE=1 DWM_OS_RELEASE=$1 bash -c \
		'source "$0/scripts/dwm-utils.sh"; printf "%s\n" "$DISTRO_FAMILY"' "$repo"
}

printf 'ID=debian\nVERSION_ID="13"\nPRETTY_NAME="Debian GNU/Linux 13 (trixie)"\n' >"$work/debian"
printf 'ID=kali\nID_LIKE=debian\n' >"$work/derivative"
printf 'ID=linuxmint\nID_LIKE="ubuntu debian"\n' >"$work/mint"
printf 'ID=ubuntu\nID_LIKE=debian\n' >"$work/ubuntu"
printf 'ID=fedora\n' >"$work/fedora"

[[ $(detect "$work/debian") == debian ]]
[[ $(detect "$work/derivative") == debian ]]
[[ $(detect "$work/mint") == ubuntu ]]
[[ $(detect "$work/ubuntu") == ubuntu ]]
[[ $(detect "$work/fedora") == unknown ]]

for profile in required recommended optional full gaming quickshell-build lightdm terminal keyring; do
	diff <(bash "$repo/scripts/dwm-packages.sh" ubuntu "$profile") \
		<(bash "$repo/scripts/dwm-packages.sh" debian "$profile")
done

# enable_debian_component edits both apt source formats under a test root.
root=$work/root
mkdir -p "$root/etc/apt/sources.list.d"
printf 'deb http://deb.debian.org/debian trixie main\ndeb http://deb.debian.org/debian-security trixie-security main non-free-firmware\n' \
	>"$root/etc/apt/sources.list"
printf 'Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie trixie-updates\nComponents: main non-free-firmware\n' \
	>"$root/etc/apt/sources.list.d/debian.sources"
printf 'Types: deb\nURIs: https://example.invalid/repo\nSuites: stable\nComponents: main\n' \
	>"$root/etc/apt/sources.list.d/other.sources"

(
	# Stubs used by the sourced install.sh function (ShellCheck 0.11 cannot see it).
	# shellcheck disable=SC2329
	sudo() { "$@"; }
	# shellcheck disable=SC2329
	warn() { printf 'WARN %s\n' "$*" >&2; }
	export DWM_TEST_MODE=1 DWM_APT_ROOT=$root
	# shellcheck disable=SC1090
	source <(sed -n '/^enable_debian_component()/,/^}/p' "$repo/install.sh")
	enable_debian_component contrib
	# A second run finds nothing to change.
	! enable_debian_component contrib 2>/dev/null
)

grep -Fxq 'deb http://deb.debian.org/debian trixie main contrib' "$root/etc/apt/sources.list"
grep -Fxq 'deb http://deb.debian.org/debian-security trixie-security main contrib non-free-firmware' "$root/etc/apt/sources.list"
grep -Fxq 'Components: main non-free-firmware contrib' "$root/etc/apt/sources.list.d/debian.sources"
grep -Fxq 'Components: main' "$root/etc/apt/sources.list.d/other.sources"
[[ -f $root/etc/apt/sources.list.dwm-titus.bak && -f $root/etc/apt/sources.list.d/debian.sources.dwm-titus.bak ]]

printf 'Debian support: PASS\n'
