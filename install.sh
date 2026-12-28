#!/usr/bin/env bash
set -euo pipefail

# Ubuntu logins default to umask 002. The session helpers refuse
# group-writable config and state, so install everything as 0644/0755.
umask 022

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
# shellcheck source=scripts/dwm-utils.sh
# shellcheck disable=SC1091
source "$REPO_DIR/scripts/dwm-utils.sh"
# shellcheck source=scripts/dwm-packages.sh
# shellcheck disable=SC1091
source "$REPO_DIR/scripts/dwm-packages.sh"

RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' CYAN='\033[0;36m' NC='\033[0m'
info() { printf "${CYAN}[INFO]${NC} %s\n" "$1"; }
ok() { printf "${GREEN}[OK]${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC} %s\n" "$1"; }
err() { printf "${RED}[ERROR]${NC} %s\n" "$1"; }

usage() {
	cat <<EOF
Usage: ./install.sh [options]

Options:
  --profile PROFILE      Install profile: core, recommended, or full.
                         Defaults to DWM_INSTALL_PROFILE or full.
  --non-interactive      Use unattended defaults and do not prompt.
  --yes                  Accept the interactive install summary.
  --install-herdr        Install verified Herdr as an optional workspace.
  --skip-herdr           Do not install Herdr.
  --install-ai-agent NAME
                         Install an AI agent for "Diagnose with AI"
                         (codex, opencode, gemini, claude, cursor-agent or
                         hermes, agy). Repeatable.
  --enable-gaming        Approve enabling the multiverse component (Ubuntu)
                         or the contrib component (Debian) and the i386
                         architecture for Steam, Gamescope, GameMode and
                         MangoHud. --enable-ubuntu-gaming is an alias.
  --skip-quickshell-build
                         Do not build Quickshell from source (it must
                         already be installed and be version 0.3.0+).
  --dry-run              Print the resolved plan and exit before changes.
  -h, --help             Show this help.
EOF
}

case "$DISTRO_FAMILY" in
ubuntu | debian)
	command -v apt-get &>/dev/null || {
		err "$DISTRO_NAME was detected, but apt-get was not found."
		exit 1
	}
	;;
*)
	err "Unsupported distribution: $DISTRO_NAME"
	err "This dwm-titus port supports Ubuntu (and its flavours and derivatives) and Debian 13 or newer."
	exit 1
	;;
esac

# Quickshell 0.3 needs Qt >= 6.6 (Ubuntu 25.04+, Debian 13+). Fail before changing anything.
UBUNTU_QT_CANDIDATE=$(apt-cache policy qt6-base-dev 2>/dev/null | sed -n 's/^ *Candidate: *//p' | head -n1)
if [[ -n $UBUNTU_QT_CANDIDATE && $UBUNTU_QT_CANDIDATE != "(none)" ]] &&
	dpkg --compare-versions "$UBUNTU_QT_CANDIDATE" lt 6.6; then
	err "This release offers Qt $UBUNTU_QT_CANDIDATE; Quickshell needs Qt 6.6 or newer (Ubuntu 25.04+ or Debian 13+)."
	exit 1
fi

BG_DIR="$HOME/Pictures/backgrounds"
MESLO_VERSION="3.4.0"
MESLO_URL="https://github.com/ryanoasis/nerd-fonts/releases/download/v${MESLO_VERSION}/Meslo.zip"
MESLO_SHA256="13b502ac8c2bd9d3161018064560e23cd42b175bb730780a270975265a19ad57"
NORDIC_THEME_URL="https://github.com/EliverLara/Nordic.git"
NORDIC_THEME_REF="master"
ARCH="$(uname -m)"
INSTALL_PROFILE="${DWM_INSTALL_PROFILE:-full}"
HERDR_INSTALL_MODE="${DWM_INSTALL_HERDR:-false}"
AI_AGENTS=()
NON_INTERACTIVE=false
ASSUME_YES=false
UBUNTU_GAMING_APPROVED=false
BUILD_QUICKSHELL=true
DRY_RUN=false

while (($# > 0)); do
	case "$1" in
	--profile)
		if (($# < 2)); then
			err "--profile requires a value."
			exit 1
		fi
		INSTALL_PROFILE=$2
		shift 2
		;;
	--profile=*)
		INSTALL_PROFILE=${1#*=}
		shift
		;;
	--non-interactive)
		NON_INTERACTIVE=true
		ASSUME_YES=true
		shift
		;;
	--yes)
		ASSUME_YES=true
		shift
		;;
	--install-herdr)
		HERDR_INSTALL_MODE=true
		shift
		;;
	--skip-herdr)
		HERDR_INSTALL_MODE=false
		shift
		;;
	--install-ai-agent)
		case ${2:-} in
		codex | opencode | gemini | claude | cursor-agent | hermes | agy) AI_AGENTS+=("$2") ;;
		*)
			err "--install-ai-agent needs codex, opencode, gemini, claude, cursor-agent, hermes or agy"
			exit 1
			;;
		esac
		shift 2
		;;
	--enable-ubuntu-gaming | --enable-gaming)
		UBUNTU_GAMING_APPROVED=true
		shift
		;;
	--skip-quickshell-build)
		BUILD_QUICKSHELL=false
		shift
		;;
	--dry-run)
		DRY_RUN=true
		shift
		;;
	-h | --help)
		usage
		exit 0
		;;
	*)
		err "Unknown option: $1"
		usage >&2
		exit 1
		;;
	esac
done

case "$INSTALL_PROFILE" in
core | minimal)
	INSTALL_PROFILE="core"
	;;
recommended | full) ;;
*)
	err "Unsupported DWM_INSTALL_PROFILE: $INSTALL_PROFILE"
	err "Supported profiles: core, recommended, full"
	exit 1
	;;
esac

case "$HERDR_INSTALL_MODE" in
auto)
	# Retain compatibility with the old value, but no longer install Herdr by
	# default for any profile.
	HERDR_INSTALL_MODE=false
	;;
1 | true | yes)
	HERDR_INSTALL_MODE=true
	;;
0 | false | no)
	HERDR_INSTALL_MODE=false
	;;
*)
	err "Unsupported DWM_INSTALL_HERDR: $HERDR_INSTALL_MODE"
	err "Supported values: auto, true, false"
	exit 1
	;;
esac

if [[ ! -t 0 || ! -t 1 ]]; then
	NON_INTERACTIVE=true
	ASSUME_YES=true
fi

if [[ $EUID -eq 0 && $DRY_RUN != true ]]; then
	err "Run this installer as a normal user. It invokes sudo only when needed."
	exit 1
fi

install_recommended_profile() {
	[[ $INSTALL_PROFILE == "recommended" || $INSTALL_PROFILE == "full" ]]
}

install_optional_profile() {
	[[ $INSTALL_PROFILE == "full" ]]
}

herdr_arch_supported() {
	case $ARCH in
	x86_64 | amd64 | aarch64 | arm64)
		return 0
		;;
	*)
		return 1
		;;
	esac
}

install_herdr_profile() {
	[[ $HERDR_INSTALL_MODE == true ]] && herdr_arch_supported
}

ubuntu_gaming_profile() {
	[[ ($DISTRO_FAMILY == "ubuntu" || $DISTRO_FAMILY == "debian") &&
		$INSTALL_PROFILE == "full" && $ARCH == "x86_64" ]]
}

# The archive component that carries Steam: multiverse on Ubuntu, contrib on Debian.
gaming_component() {
	if [[ $DISTRO_FAMILY == "debian" ]]; then
		printf 'contrib\n'
	else
		printf 'multiverse\n'
	fi
}

# Add a component to every Debian archive source, in both the deb822
# (*.sources) and the one-line (sources.list) formats. Existing lines that
# already list the component are left alone.
enable_debian_component() {
	local component=$1 file changed=false
	local apt_root=""
	[[ ${DWM_TEST_MODE:-0} == 1 ]] && apt_root=${DWM_APT_ROOT:-}

	for file in "$apt_root"/etc/apt/sources.list.d/*.sources; do
		[[ -f $file ]] || continue
		command grep -Eq '^URIs:.*debian' "$file" || continue
		if command grep -Eq '^Components:' "$file" &&
			command grep -E '^Components:' "$file" | command grep -vqw "$component"; then
			sudo cp -a "$file" "$file.dwm-titus.bak"
			sudo sed -i -E "/^Components:/{/[[:space:]]$component([[:space:]]|\$)/!s/\$/ $component/}" "$file" || return 1
			changed=true
		fi
	done
	for file in "$apt_root"/etc/apt/sources.list "$apt_root"/etc/apt/sources.list.d/*.list; do
		[[ -f $file ]] || continue
		if command grep -Eq '^deb(-src)?[[:space:]].*debian.*[[:space:]]main([[:space:]]|$)' "$file" &&
			command grep -E '^deb(-src)?[[:space:]].*debian' "$file" | command grep -vqw "$component"; then
			sudo cp -a "$file" "$file.dwm-titus.bak"
			sudo sed -i -E "/^deb(-src)?[[:space:]].*debian/{/[[:space:]]$component([[:space:]]|\$)/!s/[[:space:]]main([[:space:]]|\$)/ main $component\1/}" "$file" || return 1
			changed=true
		fi
	done
	[[ $changed == true ]] || {
		warn "No Debian archive source was found to extend with $component."
		return 1
	}
}

confirm_ubuntu_gaming() {
	local answer

	if ! ubuntu_gaming_profile || [[ $UBUNTU_GAMING_APPROVED == true ]]; then
		return
	fi
	if [[ $NON_INTERACTIVE == true ]]; then
		warn "Skipping gaming packages because $(gaming_component)/i386 changes were not approved."
		warn "Re-run with --enable-gaming to install Steam, Gamescope, GameMode and MangoHud."
		return
	fi

	printf 'Enable the %s component and i386 architecture for Steam and gaming tools? [y/N] ' "$(gaming_component)"
	read -r answer
	case "$answer" in
	y | Y | yes | YES)
		UBUNTU_GAMING_APPROVED=true
		;;
	*)
		warn "Gaming setup declined; skipping Steam, Gamescope, GameMode, and MangoHud."
		;;
	esac
}

configure_ubuntu_gaming_repositories() {
	if ! ubuntu_gaming_profile || [[ $UBUNTU_GAMING_APPROVED != true ]]; then
		return 1
	fi

	if ! dpkg --print-foreign-architectures | command grep -Fxq i386; then
		info "Adding the i386 architecture for 32-bit Steam libraries..."
		sudo dpkg --add-architecture i386 || return 1
		DWM_APT_UPDATED=0
	fi

	if [[ $DISTRO_FAMILY == "debian" ]]; then
		# Debian has no add-apt-repository; Steam lives in contrib.
		if ! apt-cache policy 2>/dev/null | command grep -q '/contrib '; then
			info "Enabling the contrib component (backups are saved as *.dwm-titus.bak)..."
			enable_debian_component contrib || return 1
			DWM_APT_UPDATED=0
		fi
		dwm_apt_update_once || return 1
		if ! package_available gamescope; then
			warn "Gamescope is not in the enabled repositories; on Debian 13 it is in trixie-backports."
		fi
		return 0
	fi

	if ! apt-cache policy 2>/dev/null | command grep -q '/multiverse '; then
		if ! command -v add-apt-repository >/dev/null 2>&1; then
			install_packages software-properties-common || return 1
		fi
		info "Enabling the multiverse component..."
		sudo add-apt-repository -y multiverse || return 1
		DWM_APT_UPDATED=0
	fi
	dwm_apt_update_once
}

configure_gamemode_access() {
	local target_user

	if [[ $INSTALL_PROFILE != "full" ]]; then
		return
	fi
	if ! getent group gamemode >/dev/null 2>&1; then
		# Ubuntu's and Debian's gamemode use polkit rather than a group; nothing to do.
		return
	fi

	target_user=$(id -un)
	if id -nG "$target_user" | tr ' ' '\n' | command grep -Fxq gamemode; then
		ok "$target_user already has GameMode tuning access."
		return
	fi

	info "Adding $target_user to the gamemode group..."
	sudo usermod -aG gamemode "$target_user"
	warn "Log out and back in before using GameMode privileged tuning."
}

install_quickshell() {
	if [[ $BUILD_QUICKSHELL != true ]]; then
		info "Skipping the Quickshell source build as requested."
		return 0
	fi
	if env -u DWM_TEST_MODE -u DWM_TEST_QUICKSHELL_VERSION \
		"$REPO_DIR/scripts/dwm-quickshell-version-check" 2>/dev/null; then
		ok "A compatible Quickshell is already installed: $(quickshell --version 2>/dev/null | head -n1)"
		return 0
	fi
	# Debian packages Quickshell 0.3+ in forky and trixie-backports; use the
	# archive build when the enabled repositories offer a compatible version.
	if [[ $DISTRO_FAMILY == "debian" ]] && debian_quickshell_package_usable; then
		info "Installing Quickshell from the Debian archive..."
		if install_packages quickshell && hash -r &&
			env -u DWM_TEST_MODE -u DWM_TEST_QUICKSHELL_VERSION \
				"$REPO_DIR/scripts/dwm-quickshell-version-check" 2>/dev/null; then
			ok "Quickshell installed from the Debian archive: $(quickshell --version 2>/dev/null | head -n1)"
			return 0
		fi
		warn "The packaged Quickshell is unusable; falling back to a source build."
	fi
	info "$DISTRO_NAME does not package a compatible Quickshell; building the pinned release from source..."
	dwm_install_package_profile quickshell-build
	"$REPO_DIR/scripts/install-quickshell-ubuntu"
}

debian_quickshell_package_usable() {
	local candidate
	candidate=$(apt-cache policy quickshell 2>/dev/null | sed -n 's/^ *Candidate: *//p' | head -n1)
	[[ -n $candidate && $candidate != "(none)" ]] &&
		dpkg --compare-versions "$candidate" ge 0.3.0
}

install_adw_gtk3_theme() {
	local version="v6.5"
	local url="https://github.com/lassekongo83/adw-gtk3/releases/download/${version}/adw-gtk3${version}.tar.xz"
	local tmp_dir

	if [[ -d /usr/share/themes/adw-gtk3 || -d $HOME/.local/share/themes/adw-gtk3 ]]; then
		ok "adw-gtk3 theme is already installed."
		return 0
	fi
	tmp_dir=$(mktemp -d)
	if ! curl --fail --location --silent --show-error "$url" --output "$tmp_dir/adw-gtk3.tar.xz"; then
		rm -rf "$tmp_dir"
		warn "Could not download adw-gtk3 (it is not packaged by Ubuntu or Debian); continuing without it."
		return 1
	fi
	sudo install -d -m 0755 /usr/share/themes
	sudo tar -xJf "$tmp_dir/adw-gtk3.tar.xz" -C /usr/share/themes
	rm -rf "$tmp_dir"
	ok "adw-gtk3 GTK theme installed system-wide."
}

package_line() {
	local profile=$1

	dwm_packages "$DISTRO_FAMILY" "$profile" | paste -sd ' ' -
}

print_summary_profile() {
	local label=$1
	local profile=$2
	local packages

	packages="$(package_line "$profile")"
	if [[ -n $packages ]]; then
		printf '  %s: %s\n' "$label" "$packages"
	else
		printf '  %s: none\n' "$label"
	fi
}

print_install_summary() {
	echo ""
	echo "Installation summary:"
	printf '  Distribution: %s\n' "$DISTRO_NAME"
	printf '  Family: %s\n' "$DISTRO_FAMILY"
	printf '  Package manager: %s\n' "$PKG_CMD"
	printf '  Profile: %s\n' "$INSTALL_PROFILE"
	printf '  Mode: %s\n' "$([[ $NON_INTERACTIVE == true ]] && echo non-interactive || echo interactive)"
	print_summary_profile "Required packages" required
	printf '  Time synchronization: enable/start timesyncd unless another provider or a mask is present\n'
	if install_recommended_profile; then
		print_summary_profile "Recommended packages" recommended
		if [[ $BUILD_QUICKSHELL == true && $DISTRO_FAMILY == debian ]] && debian_quickshell_package_usable; then
			printf '  Quickshell: Debian archive package (quickshell)\n'
		elif [[ $BUILD_QUICKSHELL == true ]]; then
			printf '  Quickshell: built from source (%s) into /usr/local if missing\n' "$(sed -n 's/^QUICKSHELL_REF=//p' "$REPO_DIR/scripts/install-quickshell-ubuntu" | tr -d '"')"
		fi
		printf '  Gear Lever: user-scoped Flathub install (%s)\n' 'it.mijorus.gearlever'
	else
		printf '  Recommended packages: skipped\n'
	fi
	if install_optional_profile; then
		print_summary_profile "Optional extras" optional
		if ubuntu_gaming_profile; then
			print_summary_profile "Gaming packages" gaming
			if [[ $UBUNTU_GAMING_APPROVED == true ]]; then
				printf '  %s + i386: approved\n' "$(gaming_component)"
			else
				printf '  %s + i386: require separate confirmation\n' "$(gaming_component)"
			fi
		fi
	else
		printf '  Optional extras: skipped\n'
	fi
	print_summary_profile "Terminal candidates" terminal
	if install_herdr_profile; then
		printf '  Herdr workspace: verified user install from https://herdr.dev/install.sh\n'
	elif [[ $HERDR_INSTALL_MODE == true ]]; then
		printf '  Herdr workspace: skipped (unsupported architecture: %s)\n' "$ARCH"
	else
		printf '  Herdr workspace: skipped (optional; use --install-herdr to enable)\n'
	fi
	if ((${#AI_AGENTS[@]})); then
		printf '  AI agents: %s (existing mise; no system repository changes)\n' "${AI_AGENTS[*]}"
	else
		printf '  AI agents: skipped (optional; use --install-ai-agent NAME or Settings)\n'
	fi
	echo ""
}

confirm_install_summary() {
	local answer

	print_install_summary

	if [[ $DRY_RUN == true ]]; then
		ok "Dry run complete; no changes were made."
		exit 0
	fi

	if [[ $ASSUME_YES == true ]]; then
		return
	fi

	printf 'Continue with installation? [y/N] '
	read -r answer
	case "$answer" in
	y | Y | yes | YES) ;;
	*)
		err "Installation cancelled."
		exit 1
		;;
	esac
}

install_meslo_nerd_font() {
	local font_dir="$HOME/.local/share/fonts/Meslo"
	local tmp_dir
	local archive

	if fc-list 2>/dev/null | command grep -Eqi 'MesloLGS (NF|Nerd Font)'; then
		ok "MesloLGS Nerd Font is already installed."
		return
	fi

	tmp_dir="$(mktemp -d)"
	archive="$tmp_dir/Meslo.zip"

	info "Downloading Meslo Nerd Font v${MESLO_VERSION}..."
	if ! curl --fail --location --show-error --silent "$MESLO_URL" --output "$archive"; then
		rm -rf "$tmp_dir"
		err "Failed to download Meslo Nerd Font."
		return 1
	fi

	if ! printf '%s  %s\n' "$MESLO_SHA256" "$archive" | sha256sum --check --status; then
		rm -rf "$tmp_dir"
		err "Meslo Nerd Font checksum verification failed."
		return 1
	fi

	mkdir -p "$font_dir"
	unzip -j -q -o "$archive" '*.ttf' -d "$font_dir"
	rm -rf "$tmp_dir"
	fc-cache -f "$font_dir" >/dev/null 2>&1
	ok "MesloLGS Nerd Font installed."
}

install_nordic_gtk_theme() {
	local target="/usr/share/themes/Nordic"
	local tmp_dir

	if [[ -d "$target/gtk-3.0" || -d "$target/gtk-4.0" ]]; then
		ok "Nordic GTK theme is already installed system-wide."
		return 0
	fi

	if ! command -v git &>/dev/null; then
		warn "git is unavailable; skipping Nordic GTK theme install."
		return 1
	fi

	tmp_dir="$(mktemp -d)"
	if ! git clone --depth 1 --branch "$NORDIC_THEME_REF" "$NORDIC_THEME_URL" "$tmp_dir/Nordic" 2>/dev/null; then
		rm -rf "$tmp_dir"
		warn "Could not download Nordic GTK theme; continuing without it."
		return 1
	fi

	sudo rm -rf "$target"
	sudo install -d -m 0755 /usr/share/themes
	sudo cp -a "$tmp_dir/Nordic" "$target"
	sudo find "$target" -type d -exec chmod 0755 {} +
	sudo find "$target" -type f -exec chmod 0644 {} +
	rm -rf "$tmp_dir"
	ok "Nordic GTK theme installed system-wide."
}

install_supported_terminal() {
	if ! dwm_install_first_available_profile terminal; then
		err "No supported terminal is available in the enabled repositories."
		return 1
	fi
}

configure_quickshell_picom_opacity() {
	local config="/etc/xdg/picom.conf"
	local backup="${config}.dwm-titus.bak"
	local tooltip_rule="^([[:space:]]*\"[0-9]+([.][0-9]+)?:window_type = 'tooltip')(\"[[:space:]]*,?[[:space:]]*)$"
	local configured_rule="^[[:space:]]*\"[0-9]+([.][0-9]+)?:window_type = 'tooltip' && name != 'quickshell'\"[[:space:]]*,?[[:space:]]*$"
	local tmp

	# Arch ships the upstream sample as /etc/xdg/picom.conf; Debian/Ubuntu only
	# install it under the docs, so Picom would run with no shadows or fading.
	if [[ ! -f $config ]]; then
		local sample
		for sample in /usr/share/doc/picom/examples/picom.sample.conf \
			/usr/share/doc/picom/examples/picom.sample.conf.gz; do
			[[ -f $sample ]] || continue
			tmp="$(mktemp)"
			if zcat -f "$sample" >"$tmp" 2>/dev/null && [[ -s $tmp ]]; then
				sudo install -D -o root -g root -m 0644 "$tmp" "$config" &&
					ok "Installed the Picom sample configuration as $config."
			fi
			rm -f "$tmp"
			break
		done
	fi
	if [[ ! -f $config ]]; then
		warn "Picom system config not found; skipping Quickshell opacity override."
		return
	fi
	# Picom 12 samples use a rules: block instead of opacity-rule.
	local tooltip_match="^([[:space:]]*match = \"window_type = 'tooltip')(\";[[:space:]]*)$"
	if sudo grep -Eq "^[[:space:]]*match = \"window_type = 'tooltip' && name != 'quickshell'\";" "$config"; then
		ok "Quickshell Picom opacity is already configured."
		return
	fi
	if sudo grep -Eq "$tooltip_match" "$config"; then
		tmp="$(mktemp)"
		# shellcheck disable=SC2024 # sudo only reads the root-owned config; the user owns $tmp
		if sudo sed -E "s/${tooltip_match}/\\1 \&\& name != 'quickshell'\\2/" "$config" >"$tmp" && [[ -s $tmp ]]; then
			[[ -f $backup ]] || sudo install -o root -g root -m 0644 "$config" "$backup"
			sudo install -o root -g root -m 0644 "$tmp" "$config"
			ok "Configured fully opaque Quickshell windows in Picom."
		else
			warn "Could not prepare the Quickshell Picom opacity override."
		fi
		rm -f "$tmp"
		return
	fi
	if sudo grep -Eq "$configured_rule" "$config"; then
		ok "Quickshell Picom opacity is already configured."
		return
	fi
	if ! sudo grep -Eq "$tooltip_rule" "$config"; then
		warn "Recognized Picom tooltip opacity rule not found; preserving $config."
		return
	fi

	tmp="$(mktemp)"
	if ! sudo sed -E \
		"s/${tooltip_rule}/\\1 \&\& name != 'quickshell'\\3/" \
		"$config" | tee "$tmp" >/dev/null; then
		rm -f "$tmp"
		warn "Could not prepare the Quickshell Picom opacity override."
		return
	fi

	if [[ ! -f $backup ]]; then
		sudo install -o root -g root -m 0644 "$config" "$backup"
	fi
	sudo install -o root -g root -m 0644 "$tmp" "$config"
	rm -f "$tmp"
	ok "Configured fully opaque Quickshell windows in Picom."
}

# The Picom sample pins backend = "glx". As the system default that overrides
# dwm-settings-picom's renderer-aware "auto" policy, so software (VM) and NVIDIA
# renderers run GLX anyway and can present stale frames (a frozen panel clock,
# a missing bar after a Quickshell restart). Only the unmodified sample line in
# a configuration this installer manages is released back to "auto".
release_picom_sample_backend() {
	local config="/etc/xdg/picom.conf"
	local sample_backend='^backend = "glx";?[[:space:]]*$'
	local tmp

	[[ -f $config ]] || return 0
	sudo grep -Eq "$sample_backend" "$config" || return 0
	sudo grep -Fq "name != 'quickshell'" "$config" || return 0
	tmp="$(mktemp)"
	# shellcheck disable=SC2024 # sudo only reads the root-owned config; the user owns $tmp
	if sudo sed -E "s/${sample_backend}/# backend = \"glx\"  # dwm-titus: chosen per renderer by dwm-settings-picom/" \
		"$config" >"$tmp" && [[ -s $tmp ]]; then
		[[ -f ${config}.dwm-titus.bak ]] || sudo install -o root -g root -m 0644 "$config" "${config}.dwm-titus.bak"
		sudo install -o root -g root -m 0644 "$tmp" "$config"
		ok "Picom backend now follows the detected renderer (GLX on Intel/AMD, XRender otherwise)."
	else
		warn "Could not release the Picom sample backend; GLX stays pinned in $config."
	fi
	rm -f "$tmp"
}

configure_displays_after_install() {
	local answer

	if [[ $NON_INTERACTIVE == true ]]; then
		warn "Display setup deferred for non-interactive installation."
		warn "Run dwm-display-setup from an X11 session after login."
		return 0
	fi
	if [[ -z ${DISPLAY:-} ]] || ! command -v xrandr >/dev/null 2>&1; then
		warn "Display setup needs an active X11 session and was deferred."
		warn "After login, run: dwm-display-setup"
		return 0
	fi
	if ! xrandr --query 2>/dev/null | awk '$2 == "connected" { found = 1 } END { exit !found }'; then
		warn "No connected X11 outputs were detected; display setup was deferred."
		return 0
	fi

	printf 'Configure persistent display resolution and positioning now? [Y/n] '
	read -r answer
	case $answer in
	n | N | no | NO)
		warn "Display setup skipped. Run dwm-display-setup when ready."
		;;
	*)
		if ! "$REPO_DIR/scripts/dwm-display-setup" wizard; then
			warn "Display setup did not complete. Existing Xorg configuration was preserved."
			warn "Run dwm-display-setup to try again."
		fi
		;;
	esac
}

detect_display_manager() {
	local unit

	unit="$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null || true)"
	case "$(basename "$unit")" in
	lightdm.service)
		echo "lightdm"
		return
		;;
	gdm.service)
		echo "gdm"
		return
		;;
	sddm.service)
		echo "sddm"
		return
		;;
	esac

	for unit in lightdm gdm sddm; do
		if command -v "$unit" &>/dev/null; then
			echo "$unit"
			return
		fi
	done
}

install_lightdm_config() {
	local lightdm_config="/etc/lightdm/lightdm.conf"
	local lightdm_seat_section="SeatDefaults"
	local lightdm_greeter_session="lightdm-slick-greeter"
	local lightdm_session_wrapper="/etc/lightdm/Xsession"
	local lightdm_logind_check=false

	lightdm_seat_section="Seat:*"
	lightdm_greeter_session="slick-greeter"
	lightdm_session_wrapper=""
	lightdm_logind_check=true

	sudo make -C "$REPO_DIR/lightdm" \
		LIGHTDM_SEAT_SECTION="$lightdm_seat_section" \
		LIGHTDM_GREETER_SESSION="$lightdm_greeter_session" \
		LIGHTDM_SESSION_WRAPPER="$lightdm_session_wrapper" \
		LIGHTDM_LOGIND_CHECK="$lightdm_logind_check" \
		install
	if command -v restorecon &>/dev/null; then
		sudo restorecon \
			"$lightdm_config" \
			/etc/lightdm/slick-greeter.conf \
			/usr/share/pixmaps/dwm-titus.jpg \
			/usr/share/pixmaps/dwm-titus-logo.png
	fi
}

echo ""
echo "╔═══════════════════════════════════════════╗"
echo "║             dwm-titus Installer           ║"
echo "╚═══════════════════════════════════════════╝"
echo ""
info "Distribution: $DISTRO_NAME"
info "Family: $DISTRO_FAMILY"
info "Package manager: $PKG_CMD"
info "Install profile: $INSTALL_PROFILE"
confirm_install_summary
confirm_ubuntu_gaming

if [[ $NON_INTERACTIVE != true ]]; then
	"$REPO_DIR/scripts/configure-build.sh"
else
	"$REPO_DIR/scripts/configure-build.sh" --non-interactive
fi

# ── Required build and runtime dependencies ──────────────
info "Installing required build and runtime dependencies..."
dwm_install_package_profile build
dwm_install_package_profile x11
dwm_install_package_profile runtime-required
dwm_install_package_profile media

info "Configuring automatic time synchronization (preserving existing providers)..."
bash "$REPO_DIR/scripts/configure-timesync.sh"
ok "Required build and runtime dependencies installed."

# ── Recommended desktop dependencies ─────────────────────
if install_recommended_profile; then
	info "Installing recommended desktop dependencies..."
	dwm_install_package_profile desktop
	dwm_install_package_profile quickshell-runtime
	dwm_install_package_profile system-management
	install_quickshell
	if ! env -u DWM_TEST_MODE -u DWM_TEST_QUICKSHELL_VERSION \
		"$REPO_DIR/scripts/dwm-quickshell-version-check"; then
		err "The installed Quickshell build is incompatible with dwm-titus."
		exit 1
	fi
	if ! dwm_install_available_package_profile screenshot-optional; then
		warn "maim is unavailable in the enabled repositories; screenshot hotkeys will remain disabled."
	fi
	dwm_install_package_profile theme
	if ! dwm_install_available_package_profile theme-gtk; then
		warn "Some GTK theme packages were unavailable in enabled repositories."
	fi
	install_nordic_gtk_theme || true
	install_adw_gtk3_theme || true
	dwm_install_package_profile fonts
	ok "Recommended desktop dependencies installed."
else
	warn "Skipping recommended desktop dependencies for core profile."
fi

if command -v picom >/dev/null 2>&1; then
	configure_quickshell_picom_opacity
	release_picom_sample_backend
fi

# ── Optional desktop extras ──────────────────────────────
if install_optional_profile; then
	if ubuntu_gaming_profile; then
		if [[ $UBUNTU_GAMING_APPROVED != true ]]; then
			warn "Gaming packages were skipped because $(gaming_component)/i386 changes were not approved."
		elif configure_ubuntu_gaming_repositories; then
			info "Installing gaming packages..."
			if ! dwm_install_available_package_profile gaming; then
				warn "Some gaming packages were unavailable in the enabled repositories."
			fi
			configure_gamemode_access
		else
			warn "$(gaming_component)/i386 setup failed; no gaming packages were installed."
		fi
	fi
	info "Installing optional desktop extras..."
	if ! dwm_install_available_package_profile optional; then
		warn "Some optional desktop extras were unavailable in enabled repositories."
	fi
	ok "Optional desktop extras processed."
else
	warn "Skipping optional desktop extras for $INSTALL_PROFILE profile."
fi

# ── Qt / GTK theming ─────────────────────────────────────
if install_recommended_profile; then
	info "Configuring Qt/GTK dark-mode dependencies..."
	# dconf: required for gsettings to persist GTK color-scheme changes
	# qt6ct / qt5ct: QT_QPA_PLATFORMTHEME backend for Qt dark mode in standalone WMs
	dwm_install_first_available_profile theme-optional ||
		warn "Neither qt6ct nor qt5ct is available - Qt apps may not respect dark mode."
	ok "Qt/GTK theming dependencies configured."
fi

# ── Fonts ────────────────────────────────────────────────
if install_recommended_profile; then
	info "Installing fonts..."
	FONT_DIR="$HOME/.local/share/fonts"
	mkdir -p "$FONT_DIR"
	install_meslo_nerd_font
	ok "Fonts installed."
fi

# ── Terminal emulator ────────────────────────────────────
terminal=""
if command -v alacritty &>/dev/null; then
	terminal="alacritty"
	ok "Preferred terminal already installed: $terminal"
else
	info "Installing the preferred Alacritty terminal from enabled repositories..."
	if dwm_install_first_available_profile terminal-primary; then
		terminal="alacritty"
		ok "Preferred terminal installed: $terminal"
	else
		warn "Alacritty is unavailable; falling back to another supported terminal."
		for t in kitty st warp-terminal xterm; do command -v "$t" &>/dev/null && {
			terminal="$t"
			break
		}; done
		if [ -z "$terminal" ]; then
			install_supported_terminal
			terminal="$(detect_terminal)"
		fi
	fi
fi

# ── Herdr terminal workspace ─────────────────────────────
if install_herdr_profile; then
	info "Installing the verified Herdr workspace for interactive terminals..."
	if "$REPO_DIR/scripts/install-herdr"; then
		ok "Herdr is installed; set DWM_HERDR=1 and use dwm-terminal to open it in $terminal."
	else
		herdr_status=$?
		if [[ $herdr_status -eq 2 ]]; then
			warn "Herdr is ready, but one or more detected agent integrations could not be installed."
		else
			warn "Herdr installation failed; Alacritty remains the default terminal."
		fi
	fi
elif [[ $HERDR_INSTALL_MODE == true ]]; then
	warn "Skipping Herdr installation on unsupported architecture: $ARCH."
fi

# ── XDG dirs + wallpapers ────────────────────────────────
if install_optional_profile && command -v xdg-user-dirs-update &>/dev/null; then
	xdg-user-dirs-update
fi

# Reuse a wallpaper collection the user already cloned under a different name
# (for example ~/Pictures/nord-background) instead of leaving the managed
# ~/Pictures/backgrounds path empty. Every wallpaper helper reads that path.
if [ ! -e "$BG_DIR" ]; then
	for bg_candidate in "$HOME/Pictures/nord-backgrounds" "$HOME/Pictures/nord-background"; do
		if [ -d "$bg_candidate" ] && [ ! -L "$bg_candidate" ]; then
			ln -s "$(basename "$bg_candidate")" "$BG_DIR" &&
				ok "Linked existing wallpapers: $BG_DIR -> $bg_candidate"
			break
		fi
	done
fi

if install_optional_profile; then
	mkdir -p "$HOME/Pictures"
	if [ ! -d "$BG_DIR" ]; then
		info "Downloading Nord wallpapers..."
		if git clone https://github.com/ChrisTitusTech/nord-background.git "$BG_DIR" 2>/dev/null; then
			ok "Wallpapers downloaded to $BG_DIR"
		else
			warn "Failed to download wallpapers. Add your own to $BG_DIR."
		fi
	else
		ok "Wallpapers already present."
	fi
fi

# ── Display manager ──────────────────────────────────────
currentdm="$(detect_display_manager)"

if [ -n "$currentdm" ]; then
	ok "Display manager already installed: $currentdm"
elif ! install_optional_profile; then
	warn "No display manager found; skipping display-manager installation for $INSTALL_PROFILE profile."
else
	info "No display manager found - installing LightDM..."
	dwm_install_package_profile lightdm
	sudo systemctl enable lightdm.service || sudo dpkg-reconfigure lightdm
	currentdm="lightdm"
	ok "LightDM installed and enabled."
fi

# ── LightDM greeter config ───────────────────────────────
slick_greeter_installed() {
	[ -e "${DWM_XGREETERS_DIR:-/usr/share/xgreeters}/slick-greeter.desktop" ]
}

if [[ $currentdm == "lightdm" ]]; then
	# The deployed lightdm.conf selects slick-greeter. An existing LightDM
	# (for example Debian's default lightdm-gtk-greeter) may not have it, and
	# pointing LightDM at a missing greeter breaks both the login screen and
	# light-locker (Super+Ctrl+L blanks the screen with no unlock prompt).
	if ! slick_greeter_installed; then
		info "Installing Slick Greeter for LightDM..."
		install_optional_package slick-greeter || true
	fi
	if slick_greeter_installed; then
		info "Deploying LightDM Slick Greeter config..."
		install_lightdm_config
		ok "LightDM config deployed."
	else
		warn "Slick Greeter is unavailable; leaving the existing LightDM greeter configuration unchanged."
	fi
fi

# ── notify-send AppArmor actions (Ubuntu) ────────────────
# Ubuntu confines notify-send to GetServerInformation and Notify, which makes
# every `notify-send --action` fall back to a plain notification. Extend the
# profile through its local include so crash/hang actions keep working.
install_notify_send_apparmor_override() {
	local apparmor_dir=${DWM_APPARMOR_DIR:-/etc/apparmor.d}
	local profile="$apparmor_dir/notify-send"
	local local_file="$apparmor_dir/local/notify-send"
	local source_file="$REPO_DIR/config/apparmor/notify-send.local"
	[ -f "$profile" ] || return 0
	grep -q 'local/notify-send' "$profile" || return 0
	if grep -q 'GetCapabilities' "$profile"; then
		return 0
	fi
	if [ -e "$local_file" ] && ! grep -q '^# Managed by dwm-titus' "$local_file" &&
		grep -qv -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$local_file"; then
		if grep -q 'GetCapabilities' "$local_file"; then
			return 0
		fi
		warn "$local_file has local changes; notification action buttons may not work. See config/apparmor/notify-send.local."
		return 0
	fi
	info "Allowing notification actions in the notify-send AppArmor profile..."
	sudo install -Dm644 "$source_file" "$local_file"
	if command -v apparmor_parser >/dev/null 2>&1 && [ -z "${DWM_APPARMOR_DIR:-}" ]; then
		sudo apparmor_parser -r "$profile" || warn "Could not reload the notify-send AppArmor profile; it applies after reboot."
	fi
	ok "notify-send can use notification actions."
}

install_notify_send_apparmor_override

# ── Build & Install ──────────────────────────────────────
cd "$REPO_DIR"
make clean
make
sudo make install \
	DATADIR="/usr/share" \
	USER_RUNTIME_DIR="${XDG_RUNTIME_DIR:-}" \
	USER_HOME="$HOME" \
	OWNER="$(id -un)" \
	XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}" \
	XDG_DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}" \
	XDG_STATE_HOME="${XDG_STATE_HOME:-$HOME/.local/state}"
# Seed before Gear Lever creates its AppImage MIME preference file.
bash "$REPO_DIR/scripts/seed-default-apps.sh"
if install_recommended_profile; then
	info "Setting up Gear Lever for AppImage management..."
	if "$REPO_DIR/scripts/install-gearlever"; then
		ok "Gear Lever is installed."
	else
		warn "Gear Lever setup failed; retry with scripts/install-gearlever when Flathub is reachable."
	fi
fi
configure_displays_after_install

# ── AI agents for "Diagnose with AI" ─────────────────────
for agent in "${AI_AGENTS[@]}"; do
	info "Installing the $agent AI agent with mise..."
	if "$REPO_DIR/scripts/dwm-install-ai-agent" "$agent"; then
		ok "$agent is installed; pick and sign in with: dwm-agent setup $agent"
	else
		warn "$agent installation failed; retry with scripts/dwm-install-ai-agent $agent."
	fi
done

# ── Done ─────────────────────────────────────────────────
echo ""
echo "╔═══════════════════════════════════════════╗"
echo "║          Installation Complete!           ║"
echo "╚═══════════════════════════════════════════╝"
echo ""
info "Detected: $DISTRO_NAME"
echo "  • Build configuration: $REPO_DIR/config.h"
echo "  • Reconfigure by removing config.h and running the installer again"
echo "  • Display setup: dwm-display-setup"
echo "  • Log out and select 'dwm', or start with: startx"
if [[ $currentdm == "lightdm" ]]; then
	echo "  • Start LightDM now (optional): sudo systemctl start lightdm.service"
fi
if ! command -v firefox >/dev/null 2>&1 &&
	! command -v firefox-esr >/dev/null 2>&1 &&
	! command -v chromium >/dev/null 2>&1 &&
	! command -v google-chrome >/dev/null 2>&1 &&
	! command -v brave-browser >/dev/null 2>&1; then
	echo "  • No web browser detected; install firefox-esr or chromium for SUPER+B and web apps"
fi
if [[ $DISTRO_FAMILY == "debian" ]]; then
	echo "  • Minimal Debian: enable trixie-backports for prebuilt quickshell/gamescope if desired,"
	echo "    and ensure NetworkManager owns interfaces previously configured in /etc/network/interfaces"
fi
echo ""
echo "  SUPER+/   keybind viewer     SUPER+X  terminal"
echo "  SUPER+F1  control center     SUPER+R  app launcher"
echo "  SUPER+Q   close window"
echo ""
echo "  Full reference: https://github.com/kokul22/dwm-titus-ubuntu/blob/main/docs/src/content/keybinds.md or SUPER+/ in dwm"
echo ""
