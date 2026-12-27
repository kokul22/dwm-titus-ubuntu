#!/usr/bin/env bash
# Shared package capability map for dwm-titus installers and diagnostics.

# Resolve the host Ubuntu release (for example 24.04 or 26.04).
dwm_ubuntu_release() {
	if [[ -n ${VERSION_ID:-} ]]; then
		printf '%s\n' "$VERSION_ID"
	else
		(
			# shellcheck disable=SC1091
			source /etc/os-release
			printf '%s\n' "${VERSION_ID:-}"
		)
	fi
}

dwm_packages() {
	local family=$1
	local profile=$2

	# Debian 13+ ships every package in this map under the same name (Steam is
	# in contrib, Gamescope in trixie-backports); optional profiles skip names
	# that are unavailable, so Debian reuses the Ubuntu lists.
	[[ $family == debian ]] && family=ubuntu

	case "$family:$profile" in
	ubuntu:provider-policy)
		# package, virtual capability, alternative executable commands
		printf '%s\n' $'power-profiles-daemon\tpower-profiles-daemon\tpowerprofilesctl,tlp' $'xserver-xorg\txserver-xorg-core\tXorg,Xlibre'
		;;
	ubuntu:build)
		printf '%s\n' \
			build-essential pkg-config libx11-dev libx11-xcb-dev libxft-dev \
			libxinerama-dev libxrender-dev libimlib2-dev libxcb1-dev libxcb-res0-dev libxcb-xfixes0-dev \
			libxcb-util-dev libfreetype-dev libfontconfig-dev
		;;
	ubuntu:quickshell-build)
		# Ubuntu does not package Quickshell; it is built from a pinned release.
		printf '%s\n' \
			cmake ninja-build pkg-config build-essential git \
			qt6-base-dev qt6-base-private-dev qt6-declarative-dev qt6-declarative-private-dev \
			qt6-shadertools-dev qt6-svg-dev qt6-wayland-dev qt6-wayland-private-dev spirv-tools libcli11-dev \
			libjemalloc-dev libdrm-dev libgbm-dev libegl-dev libvulkan-dev libwayland-dev wayland-protocols \
			libxcb1-dev libpipewire-0.3-dev libpam0g-dev libpolkit-agent-1-dev \
			libpolkit-gobject-1-dev libglib2.0-dev
		;;
	ubuntu:quickshell-runtime)
		printf '%s\n' \
			qt6-svg-plugins qt6-wayland qml6-module-qtquick qml6-module-qtquick-controls \
			qml6-module-qtquick-layouts qml6-module-qtquick-window qml6-module-qtquick-templates \
			qml6-module-qtqml qml6-module-qtqml-workerscript libjemalloc2
		;;
	ubuntu:ci-smoke)
		dwm_packages "$family" build
		printf '%s\n' python3 dbus-daemon util-linux procps \
			xvfb xdotool x11-utils x11-xserver-utils xsettingsd \
			jq inotify-tools gawk fonts-noto-core x11-xkb-utils xinput \
			python3-gi gir1.2-gtk-3.0 gir1.2-gtk-4.0
		;;
	ubuntu:media)
		printf '%s\n' celluloid mpv sxiv python3 desktop-file-utils
		;;
	ubuntu:x11)
		printf '%s\n' xserver-xorg xinit xauth x11-xserver-utils xinput x11-xkb-utils xkbset
		;;
	ubuntu:runtime-required)
		printf '%s\n' dbus-x11 curl git procps psmisc unzip util-linux xclip xdotool x11-utils xdg-utils
		dwm_packages "$family" keyring
		;;
	ubuntu:keyring)
		# The daemon alone cannot unlock the login keyring through PAM.
		printf '%s\n' gnome-keyring libpam-gnome-keyring
		;;
	ubuntu:desktop)
		printf '%s\n' \
			thunar picom python3 feh dex mate-polkit xsettingsd bubblewrap libseccomp2 \
			alsa-utils brightnessctl dbus-bin inotify-tools jq pulseaudio-utils pipewire pavucontrol \
			pipewire-pulse wireplumber libnotify-bin light-locker i3lock xss-lock wmctrl xserver-xorg-input-libinput \
			bluez blueman playerctl upower power-profiles-daemon flatpak xdg-desktop-portal-gtk \
			network-manager-gnome
		;;
	ubuntu:system-management)
		printf '%s\n' \
			packagekit gir1.2-packagekitglib-1.0 python3-gi python3-apt accountsservice cups \
			system-config-printer
		;;
	ubuntu:system-management-optional)
		printf '%s\n' lxqt-admin software-properties-gtk synaptic
		;;
	ubuntu:source-update)
		# Dependencies introduced after the initial installation that the supported
		# source-checkout synchronization path must reconcile for existing systems.
		printf '%s\n' xsettingsd xkbset bubblewrap libseccomp2
		dwm_packages "$family" wifi
		dwm_packages "$family" keyring
		;;
	ubuntu:wifi)
		printf '%s\n' network-manager wpasupplicant wireless-regdb
		;;
	ubuntu:desktop-optional)
		printf '%s\n' \
			gvfs gvfs-backends tumbler thunar-archive-plugin file-roller \
			xdg-user-dirs rsync smartmontools autorandr
		dwm_packages "$family" wifi
		;;
	ubuntu:gaming)
		# Steam needs the multiverse component and the i386 architecture.
		if [[ ${ARCH:-$(uname -m)} == x86_64 ]]; then
			printf '%s\n' steam-installer gamescope gamemode mangohud
		fi
		;;
	ubuntu:theme)
		printf '%s\n' dconf-cli dconf-gsettings-backend adwaita-icon-theme papirus-icon-theme
		;;
	ubuntu:theme-gtk)
		printf '%s\n' \
			arc-theme yaru-theme-gtk gnome-themes-extra numix-gtk-theme bluebird-gtk-theme
		;;
	ubuntu:theme-optional)
		# nwg-look exists on Debian 13+ and Ubuntu 26.04+; lxappearance everywhere.
		printf '%s\n' qt6ct qt5ct nwg-look lxappearance
		;;
	ubuntu:fonts)
		printf '%s\n' fonts-noto-color-emoji fonts-noto-mono fonts-noto-core
		;;
	ubuntu:qml-development)
		printf '%s\n' qt6-declarative-dev-tools
		;;
	ubuntu:qml-validation)
		printf '%s\n' xsettingsd
		dwm_packages "$family" qml-development
		;;
	ubuntu:lightdm)
		printf '%s\n' lightdm slick-greeter
		;;
	ubuntu:terminal)
		printf '%s\n' alacritty kitty
		;;
	ubuntu:terminal-primary)
		printf '%s\n' alacritty
		;;
	ubuntu:screenshot-optional)
		printf '%s\n' maim
		;;
	ubuntu:required)
		dwm_packages "$family" build
		dwm_packages "$family" x11
		dwm_packages "$family" runtime-required
		dwm_packages "$family" media
		;;
	ubuntu:recommended)
		dwm_packages "$family" desktop
		dwm_packages "$family" quickshell-runtime
		dwm_packages "$family" system-management
		dwm_packages "$family" screenshot-optional
		dwm_packages "$family" theme
		dwm_packages "$family" theme-gtk
		dwm_packages "$family" fonts
		;;
	ubuntu:optional)
		dwm_packages "$family" theme-optional
		dwm_packages "$family" desktop-optional
		dwm_packages "$family" system-management-optional
		;;
	ubuntu:full)
		dwm_packages "$family" required
		dwm_packages "$family" recommended
		dwm_packages "$family" optional
		dwm_packages "$family" gaming
		;;
	*)
		return 1
		;;
	esac
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
	[[ $# == 2 ]] || {
		printf 'usage: %s FAMILY PROFILE\n' "$0" >&2
		exit 2
	}
	dwm_packages "$1" "$2"
	exit $?
fi

dwm_install_package_profile() {
	local profile=$1
	local packages=()
	local package

	while IFS= read -r package; do
		[[ -n $package ]] || continue
		if dwm_package_provider_installed "$package"; then
			printf '%s\n' \
				"Retaining installed provider; skipping $package." >&2
			continue
		fi
		packages+=("$package")
	done < <(dwm_packages "$DISTRO_FAMILY" "$profile")

	if ((${#packages[@]} == 0)); then
		return 0
	fi

	install_packages "${packages[@]}"
}

dwm_package_provider_installed() {
	local package=$1 candidate capability commands command
	local -a alternatives=()
	while IFS=$'\t' read -r candidate capability commands; do
		[[ $candidate == "$package" ]] || continue
		IFS=, read -r -a alternatives <<<"$commands"
		for command in "${alternatives[@]}"; do
			[[ $command == - ]] || { command -v "$command" >/dev/null 2>&1 && return 0; }
		done
		dpkg-query -W -f='${Status}' "$capability" 2>/dev/null | command grep -q 'install ok installed'
		return $?
	done < <(dwm_packages ubuntu provider-policy)
	return 1
}

dwm_install_available_package_profile() {
	local profile=$1
	local package
	local status=0

	while IFS= read -r package; do
		[[ -n $package ]] || continue
		if ! install_optional_package "$package"; then
			printf 'Skipping unavailable optional package: %s\n' "$package" >&2
			status=1
		fi
	done < <(dwm_packages "$DISTRO_FAMILY" "$profile")

	return "$status"
}

dwm_install_first_available_package() {
	local package

	for package in "$@"; do
		if install_optional_package "$package" 2>/dev/null; then
			return 0
		fi
	done

	return 1
}

dwm_install_first_available_profile() {
	local profile=$1
	local packages=()
	local package

	while IFS= read -r package; do
		[[ -n $package ]] && packages+=("$package")
	done < <(dwm_packages "$DISTRO_FAMILY" "$profile")

	if ((${#packages[@]} == 0)); then
		return 1
	fi

	dwm_install_first_available_package "${packages[@]}"
}
