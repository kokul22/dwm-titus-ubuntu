---
title: Desktop Dependencies
description: The Debian and Ubuntu packages and services behind each part of the dwm-titus desktop, including install profiles and build tools.
navLabel: Dependencies
eyebrow: Start here
---

# Dependencies

dwm-titus for Ubuntu & Debian combines **dwm, Quickshell, and Xorg** with
services for audio, networking, power, authentication, and application
integration. Supported systems are Debian 13 "trixie" or newer and Ubuntu 25.04
or newer (developed on 26.04 LTS), plus derivatives that report
`ID_LIKE=debian` or `ID_LIKE=ubuntu`.

This guide describes the major direct dependencies selected by the installer,
not an inventory of your machine or every transitive library. apt and Flatpak
resolve additional dependencies, including Quickshell's Qt/QML runtime.
The [shared package map](https://github.com/kokul22/dwm-titus-ubuntu/blob/main/scripts/dwm-packages.sh)
and [installer](https://github.com/kokul22/dwm-titus-ubuntu/blob/main/install.sh)
are the source of truth for package selection and conditional installation.
Debian reuses the Ubuntu package names; optional packages that a release does
not carry are skipped.

## Installation Profiles

| Choice | What it installs |
| --- | --- |
| `core` | Build tools and libraries, X11, required runtime utilities, media applications, and one supported terminal. It does not install the complete Quickshell desktop. |
| `recommended` | Core plus Quickshell, desktop services, system-management prerequisites, themes, fonts, and Gear Lever. Screenshot and some theme packages are attempted with failure-tolerant handling. |
| `full` | Recommended plus optional file management, administration and toolkit utilities, wallpapers, and (after approval) gaming integrations. Installs LightDM if no display manager is detected. |

In the tables below, **Core** means every profile, **Desktop** means
recommended and full, and **Full** means an optional extra attempted by full.

Preview the actual installation plan before making changes:

```sh
./install.sh --dry-run --non-interactive --profile recommended
```

## Window Manager and Desktop Shell

| Piece | Dependencies | Role and selection |
| --- | --- | --- |
| System foundation | Debian or Ubuntu, apt/dpkg, systemd | Host package management, system services, and user sessions. |
| Display server | `xserver-xorg`, `xinit`, `xauth` | Core. X11 graphics and `startx` support. This is not a Wayland session. |
| Window manager | Repository-built `dwm` | Tiling, floating windows, tags, focus, window rules, and monitor management. |
| Desktop shell | `quickshell` 0.3.0+ and managed repository QML | Desktop. Panels, launcher, tray, notifications, Control Center, and Settings. Debian uses the archive package when an enabled repository offers 0.3.0+ (for example `trixie-backports`); Ubuntu builds the pinned release with `scripts/install-quickshell-ubuntu`. Needs Qt 6.6+. |
| Quickshell runtime | `qt6-svg-plugins`, `qt6-wayland`, `qml6-module-qtquick*`, `qml6-module-qtqml*`, `libjemalloc2` | Desktop. QML modules used by the managed shell. |
| Compositor | `picom` | Desktop. Compositing, opacity, shadows, and visual effects. |
| Wallpaper | `feh` | Desktop. Applies wallpaper through the managed helpers. Full additionally downloads the Nord wallpaper collection. |
| Session communication | `dbus-x11`, systemd user services | Core D-Bus session support. |
| Application autostart | `dex` | Desktop. Fallback for XDG autostart. |
| Login screen | `lightdm`, `slick-greeter` | Full, only when no display manager is detected. An existing GDM, SDDM, or LightDM is kept and gains a dwm session entry. |
| Terminal | `alacritty`, with `kitty` as fallback | Core. |
| Screen locking | `light-locker`, `i3lock`, `xss-lock` | Desktop. Locking follows the saved power and locking policy. |

## Hardware and System Services

| Piece | Dependencies | Role and selection |
| --- | --- | --- |
| Audio engine | `pipewire`, `wireplumber`, `pipewire-pulse` | Desktop. Audio processing, device policy, and PulseAudio compatibility. |
| Audio tools | `alsa-utils`, `pulseaudio-utils`, `pavucontrol` | Desktop. Mixer commands and a standalone audio control. |
| Network connections | `network-manager`, `wpasupplicant`, `wireless-regdb` | Full and source updates. Backend for networking controls, including Wi-Fi. |
| Network editor and tray | `network-manager-gnome` | Desktop. The advanced editor behind Edit Connections. |
| Bluetooth | `bluez`, `blueman` | Desktop. |
| Battery and power profiles | `upower`, `power-profiles-daemon` | Desktop. An existing TLP installation is respected. |
| Brightness | `brightnessctl` | Desktop. |
| Display and input controls | `x11-xserver-utils`, `xinput`, `x11-xkb-utils`, `xkbset`, `xserver-xorg-input-libinput` | Core/Desktop. Monitor layout, input settings, keyboard layouts, and accessibility. |
| Authorization dialogs | polkit, `mate-polkit` | Desktop. Privileged operations use narrow installed helpers. |
| Credential storage | `gnome-keyring`, `libpam-gnome-keyring` | Core. Automatic unlock also requires the display manager's PAM stack to load `pam_gnome_keyring.so`. |

## Applications and Desktop Integration

| Piece | Dependencies | Role and selection |
| --- | --- | --- |
| File manager | `thunar` | Desktop. Fresh-account folder default. |
| File access and archives | `gvfs`, `gvfs-backends`, `tumbler`, `thunar-archive-plugin`, `file-roller` | Full. |
| Standard user folders | `xdg-user-dirs` | Full. |
| Default apps | `xdg-utils`, `desktop-file-utils` | Core. |
| Media | `celluloid`, `mpv`, `sxiv`, `playerctl` | Core (players) and Desktop (media controls). |
| Screenshots | `maim`, managed `dwm-screenshot` | Attempted for Desktop; a missing `maim` only disables screenshot hotkeys. |
| Clipboard and window tools | `xclip`, `xdotool`, `x11-utils`, `wmctrl` | Core/Desktop. |
| Notifications | Quickshell, `libnotify-bin` | Desktop. |
| Sandboxed applications | `flatpak`, `xdg-desktop-portal-gtk`, Gear Lever | Desktop. Flathub is configured for the user. |
| Software management | `packagekit`, `gir1.2-packagekitglib-1.0`, `python3-gi`, `python3-apt` | Desktop. Update discovery and system-management integration. Mutation needs PackageKit 1.3.5+ or a distro TOCTOU backport (Debian 13 `1.3.1-1+deb13u1`, Ubuntu `1.3.4-3ubuntu1`). |
| User accounts and printing | `accountsservice`, `cups`, `system-config-printer` | Desktop. |
| Administration tools | `lxqt-admin`, `software-properties-gtk`, `synaptic` | Full, when the release carries them (Debian has no `software-properties-gtk`). |
| Toolkit and disk utilities | `rsync`, `smartmontools`, `autorandr`, `qt6ct`, `qt5ct`, `nwg-look`, `lxappearance` | Full. |

## Appearance

| Piece | Dependencies | Role and selection |
| --- | --- | --- |
| GTK settings | `xsettingsd`, `dconf-cli`, `dconf-gsettings-backend` | Desktop. |
| Icons | `adwaita-icon-theme`, `papirus-icon-theme` | Desktop. |
| GTK themes | `arc-theme`, `yaru-theme-gtk`, `gnome-themes-extra`, `numix-gtk-theme`, `bluebird-gtk-theme` | Attempted for Desktop. Nordic has a separate installation path. |
| Fonts | `fonts-noto-color-emoji`, `fonts-noto-mono`, `fonts-noto-core`, Meslo Nerd Font | Desktop. Meslo uses the installer's separate font setup. |
| Cursors | Bundled Capitaine cursors | Installed under `/usr/local/share/icons` and linked into the user's icon directory. |

## Gaming

| Selection | Dependencies | Purpose |
| --- | --- | --- |
| Full gaming on x86_64 (`--enable-gaming`) | `steam-installer`, `gamescope`, `gamemode`, `mangohud` | Enables the i386 architecture plus `multiverse` (Ubuntu) or `contrib` (Debian) after approval. Gamescope on Debian trixie comes from `trixie-backports`. |

## Build and Validation Dependencies

The source installer compiles dwm, so even `core` selects these build packages:
`build-essential`, `pkg-config`, `libx11-dev`, `libx11-xcb-dev`, `libxft-dev`,
`libxinerama-dev`, `libxrender-dev`, `libimlib2-dev`, `libxcb1-dev`,
`libxcb-res0-dev`, `libxcb-xfixes0-dev`, `libxcb-util-dev`, `libfreetype-dev`,
and `libfontconfig-dev`.

- **Quickshell source build (Ubuntu):** CMake, Ninja, and the Qt 6 base,
  declarative, shadertools, SVG, and Wayland development packages, plus
  PipeWire, PAM, polkit, and GLib headers (`quickshell-build` map).
- **QML validation:** `qt6-declarative-dev-tools` and `xsettingsd`.
- **Headless smoke testing:** `xvfb`, `dbus-daemon`, `gawk`, `fonts-noto-core`,
  `x11-xkb-utils`, `xinput`, and the build tools (`ci-smoke` map).

For installation steps, return to [Installation](/install.html). For the
underlying contracts, see the
[project specification](https://github.com/kokul22/dwm-titus-ubuntu/blob/main/SPEC.md).
