#!/usr/bin/env bash
# ─────────────────────────────────────────────────────────
# dwm-utils.sh — Shared utility library for dwm-titus
# Source this file from other scripts:
#   source "$(dirname "$0")/dwm-utils.sh"
# ─────────────────────────────────────────────────────────

# ── Distribution and package manager ────────────────────
DISTRO_ID="unknown"
DISTRO_NAME="Unknown Linux"
DISTRO_FAMILY="unknown"
DWM_PACKAGE_COMMAND=()
OS_RELEASE_FILE="/etc/os-release"
if [[ ${DWM_TEST_MODE:-0} == 1 && -n ${DWM_OS_RELEASE:-} ]]; then
	OS_RELEASE_FILE=$DWM_OS_RELEASE
fi

if [[ -r $OS_RELEASE_FILE ]]; then
	# shellcheck disable=SC1090
	source "$OS_RELEASE_FILE"
	# shellcheck disable=SC2034 # read by scripts that source this library
	DISTRO_ID="${ID:-unknown}"
	DISTRO_NAME="${PRETTY_NAME:-${NAME:-Unknown Linux}}"
fi

# Ubuntu and its official flavours (Kubuntu, Xubuntu, Lubuntu, Ubuntu MATE,
# Ubuntu Budgie, Ubuntu Studio, Ubuntu Cinnamon, Ubuntu Unity) and derivatives
# that declare ID_LIKE=ubuntu (Linux Mint, Pop!_OS, Zorin, elementary) all use
# the Ubuntu archive and apt. Debian (13 "trixie" or newer) and derivatives
# that declare ID_LIKE=debian without ubuntu use the same apt package names,
# so they share the Ubuntu package map with a few Debian-specific steps.
case " ${ID:-} ${ID_LIKE:-} " in
*" ubuntu "*)
	DISTRO_FAMILY="ubuntu"
	;;
*" debian "*)
	DISTRO_FAMILY="debian"
	;;
esac

case "$DISTRO_FAMILY" in
ubuntu | debian)
	if ((EUID == 0)); then
		DWM_PACKAGE_COMMAND=(env DEBIAN_FRONTEND=noninteractive apt-get install -y)
	else
		DWM_PACKAGE_COMMAND=(sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y)
	fi
	PKG_CMD="apt-get install"
	;;
*)
	PKG_CMD="unavailable"
	;;
esac
export PKG_CMD

DWM_APT_UPDATED=${DWM_APT_UPDATED:-0}
dwm_apt_update_once() {
	[[ $DWM_APT_UPDATED == 1 ]] && return 0
	if ((EUID == 0)); then
		apt-get update
	else
		sudo apt-get update
	fi && DWM_APT_UPDATED=1
}

install_packages() {
	case "$DISTRO_FAMILY" in
	ubuntu | debian)
		dwm_apt_update_once || return 1
		"${DWM_PACKAGE_COMMAND[@]}" "$@"
		;;
	*)
		printf 'Unsupported distribution: %s (Ubuntu, an Ubuntu flavour or Debian is required)\n' "$DISTRO_NAME" >&2
		return 1
		;;
	esac
}

package_available() {
	local candidate
	case "$DISTRO_FAMILY" in
	ubuntu | debian)
		candidate=$(apt-cache policy "$1" 2>/dev/null | awk '/Candidate:/ { print $2; exit }')
		[[ -n $candidate && $candidate != "(none)" ]]
		;;
	*)
		return 1
		;;
	esac
}

# Report whether a Debian package is installed (dpkg database).
dwm_package_installed() {
	dpkg-query -W -f='${Status}' "$1" 2>/dev/null | command grep -q 'install ok installed'
}

install_optional_package() {
	local package=$1

	if package_available "$package"; then
		install_packages "$package"
		return
	fi

	printf 'Optional package is unavailable in enabled repositories: %s\n' "$package" >&2
	return 1
}

# ── Hardware Detection ──────────────────────────────────

# Detect GPU type: nvidia, amd, intel, or unknown
detect_gpu() {
	if command -v lspci &>/dev/null; then
		local vga
		vga=$(lspci 2>/dev/null | command grep -i 'vga\|3d\|display' || true)
		if echo "$vga" | command grep -qi nvidia; then
			echo "nvidia"
		elif echo "$vga" | command grep -qi 'amd\|radeon'; then
			echo "amd"
		elif echo "$vga" | command grep -qi intel; then
			echo "intel"
		else
			echo "unknown"
		fi
	else
		echo "unknown"
	fi
}

# Detect battery device name (e.g., BAT0, BAT1)
detect_battery() {
	command ls /sys/class/power_supply/ 2>/dev/null | command grep -E '^BAT[0-9]' | head -1
}

# Detect AC adapter name (e.g., ACAD, AC0, ADP1)
detect_adapter() {
	command ls /sys/class/power_supply/ 2>/dev/null | command grep -Ev '^BAT' | head -1
}

# Detect if running on a laptop (has battery)
is_laptop() {
	[ -n "$(detect_battery)" ]
}

# Detect first available terminal emulator
detect_terminal() {
	for t in dwmterm alacritty kitty st warp-terminal xterm; do
		if command -v "$t" &>/dev/null; then
			echo "$t"
			return
		fi
	done
	echo "xterm"
}
