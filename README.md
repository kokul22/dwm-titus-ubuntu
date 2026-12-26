<div align="center">
  <img alt="dwm-titus logo" src="./branding/anaconda/usr/share/anaconda/pixmaps/ctt-logo.png" />
  <p><strong>A fast, focused X11 desktop for Ubuntu and Debian, built for keyboard-driven work.</strong></p>
  <p>
    <a href="https://dwm.christitus.com">Documentation</a> |
    <a href="https://github.com/ChrisTitusTech/dwm-titus/releases/latest">Latest release</a> |
    <a href="./CHANGELOG.md">Changelog</a> |
    <a href="./CONTRIBUTING.md">Contributing</a>
  </p>
</div>

![The dwm-titus desktop with its Quickshell panel](./dwm-titus-qs-4x.webp)

dwm-titus is a complete, lightweight X11 desktop with sensible defaults,
guided installation, and powerful customization. It is designed for people who
want a responsive keyboard-first workflow without having to assemble every
part themselves.

**This is the Ubuntu port of dwm-titus.** It installs only the desktop
environment (patched dwm, the Quickshell panel/Control Center/Settings, and the
managed scripts and configs) on an existing Ubuntu system. The Fedora ISO,
kickstart, and RPM packaging from upstream are removed. It supports Ubuntu
25.04 and newer (developed on 26.04 LTS) and every official flavour (Kubuntu,
Xubuntu, Lubuntu, Ubuntu MATE, Ubuntu Budgie, Ubuntu Studio, ...), plus
derivatives whose `/etc/os-release` reports `ID_LIKE=ubuntu` and that are based
on such a release. Quickshell needs Qt 6.6 or newer, so 24.04-based systems
(Qt 6.4) are not supported. See
[docs/UBUNTU-PORT.md](docs/UBUNTU-PORT.md) for what changed.

**Debian is supported too.** Debian 13 "trixie" and newer (Qt 6.8), plus
derivatives whose `/etc/os-release` reports `ID_LIKE=debian`, use the same
installer and package names. On Debian the installer:

- enables the `contrib` component (instead of Ubuntu's `multiverse`) and the
  i386 architecture when you approve gaming, keeping a `*.dwm-titus.bak` copy
  of every apt source file it edits;
- installs Quickshell from the Debian archive when an enabled repository offers
  version 0.3.0 or newer (forky/sid, or `trixie-backports`), and otherwise
  builds the pinned release from source exactly as on Ubuntu;
- skips packages Debian does not carry (Software & Updates, and Gamescope on
  plain trixie, which is available from `trixie-backports`).

## What You Get

| Experience | What it includes |
| --- | --- |
| **A focused desktop** | Automatic window tiling, nine workspaces, fast keyboard navigation, multi-monitor support, and flexible fullscreen modes. |
| **Everyday essentials** | A polished panel with a keyboard layout switcher, application launcher, system tray, Control Center, Settings, notifications, screenshots, audio, brightness, and power controls. |
| **Easy discovery** | A searchable window overview across tags, an interactive keybind viewer, guided display setup, built-in diagnostics, workstation self-heal, and clear unsupported-feature reporting. |
| **Personal configuration** | Visual layout, per-tag gap and scale controls, optional floating titlebars, plus live-reloading hotkeys, themes, and window rules, with local configuration preserved across upgrades. |
| **Simple installation** | One installer for an existing Ubuntu (or Ubuntu flavour) or Debian 13+ system. |

> dwm-titus is an X11 desktop. A Wayland-native session is not currently part
> of the project scope.

## Install

```bash
git clone <this repository> ~/dwm-titus-ubuntu
cd ~/dwm-titus-ubuntu

./install.sh --dry-run --non-interactive --profile recommended
./install.sh --profile recommended
```

The dry run shows the dependency and installation plan before anything changes.
The installer requires an Ubuntu- or Debian-family `/etc/os-release` and `apt-get`,
preserves existing personal configuration, installs dependencies with apt,
builds and installs dwm, and builds Quickshell from source (Ubuntu does not
package it) with `scripts/install-quickshell-ubuntu`. On Debian a packaged
Quickshell 0.3+ is used when available.

| Profile | Includes |
| --- | --- |
| `core` | The X11 session, required dependencies, and one terminal emulator. |
| `recommended` | The complete everyday desktop, including Alacritty, Thunar, Quickshell, theming, screenshots, audio, brightness, and the PackageKit, python3-apt, AccountsService, CUPS, and printer-tool prerequisites for system management. |
| `full` | The recommended desktop plus file-manager integrations, wallpaper, display-manager, and optional extras. |

Useful options:

- `--profile full --enable-gaming` installs Steam, gamescope, GameMode and MangoHud (enables i386 plus multiverse on Ubuntu or contrib on Debian). `--enable-ubuntu-gaming` still works as an alias.
- `--skip-quickshell-build` skips the Quickshell source build (use an existing `quickshell` ≥ 0.3.0).
- Rebuild Quickshell after Qt upgrades with `scripts/install-quickshell-ubuntu --force`.

Display manager: an existing display manager (GDM, SDDM, LightDM) is kept and
`dwm` is added to its session list (`/usr/share/xsessions/dwm.desktop`).
LightDM with Slick Greeter is installed only when no display manager exists.
On Ubuntu 25.10+/GNOME 50 the GNOME session itself is Wayland-only, but GDM can
still start X11 sessions such as dwm. Choose **dwm** from the gear menu on the
login screen.

The desktop updater (Settings > System) follows the `main` branch of the git
source recorded in `/etc/dwm-titus/source`, which defaults to this checkout.
Install with `make DWM_SOURCE=https://github.com/<you>/<fork>.git` or edit
that file to follow a fork. It never pulls the Fedora-only upstream.

`maim` is an optional dependency used only by the screenshot hotkeys. If it is
unavailable, installation continues and reports that the screenshot hotkeys
remain disabled; invoking one makes `dwm-screenshot` exit with
`dwm-screenshot: maim is not installed`. `xclip` and `xdotool` remain required
runtime dependencies for the X11 desktop and its other managed helpers.
Every profile includes `gnome-keyring` and `gnome-keyring-pam` for credential
storage and password-login unlock support. Automatic unlock also requires the display manager's PAM stack to
load `pam_gnome_keyring.so` and matching account/keyring passwords.

## Dependencies

See [Desktop Dependencies](https://dwm.christitus.com/dependencies.html) for the
packages behind each desktop component, installation-profile differences, and
build, gaming, and image-specific dependencies.

## First Login

**Super** is the Windows key on most keyboards.

| Action | Keybind |
| --- | --- |
| Open the application launcher | <kbd>Super</kbd> + <kbd>R</kbd> |
| Open Alacritty terminal | <kbd>Super</kbd> + <kbd>X</kbd> |
| Open Control Center | <kbd>Super</kbd> + <kbd>F1</kbd> |
| Show the interactive keybind viewer | <kbd>Super</kbd> + <kbd>/</kbd> |
| Close the focused window | <kbd>Super</kbd> + <kbd>Q</kbd> |
| Switch workspace | <kbd>Super</kbd> + <kbd>1-9</kbd> |
| Open the power menu | <kbd>Super</kbd> + <kbd>Ctrl</kbd> + <kbd>Q</kbd> |

With a display manager, select the `dwm` session when logging in. From a TTY,
start the session with:

```bash
startx
```

## Customize Your Desktop

Most personal settings live under:

```text
${XDG_CONFIG_HOME:-$HOME/.config}/dwm-titus/
```

Hotkeys, themes, and window rules reload when their TOML files are saved.
Advanced compile-time preferences live in the user-owned `config.h`, which the
installer and future upgrades preserve. `${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/` is managed
by dwm-titus and replaced on every update, so don't keep local edits there.

The installer also provides `dwm-settings-display` and its root-owned
`libexec/dwm-titus/dwm-settings-display-root` persistence helper. Live display
discovery and previews require `xrandr`; hotplug watching requires `udevadm`;
only persistent Xorg install and rollback require `pkexec`. Named profiles live
under the `display-profiles/` directory in the XDG path above.
Run `dwm-display-setup detect`, then `dwm-display-setup`, for a guided wizard
that detects outputs and configures modes, positions, rotation, and the primary
display with a reversible preview. Persistent generation selects compatible
TearFree or NVIDIA Full Composition Pipeline behavior automatically; pass
`--force-full-composition-pipeline off` to disable the NVIDIA default.
The adjacent `dwm-settings-input` provider uses `xinput`, `setxkbmap` for
keyboard settings, `xkbset` for session-wide AccessX controls, and `udevadm`
for stable device identity and hotplug events. Kept values are stored in
`input-settings.conf` in the same XDG directory; `DWM_INPUT_SETTINGS_FILE` can
select another file.

The compositor settings in **Settings -> Appearance -> Compositor** and the CLI
helper `dwm-settings-picom` manage window opacity and rendering backends. Sliders
adjust active and inactive window opacity with live persistence in the active configuration
(resolved from `DWM_PICOM_CONFIG`, a running Picom `--config` argument, or standard
fallback paths `~/.config/picom.conf` and `~/.config/picom/picom.conf`). The automatic
backend policy selects GLX for accelerated Intel/AMD graphics and falls back to XRender
on NVIDIA or software rendering, with manual GLX, XRender, and EGL overrides available.
Edits preserve custom comments and includes with up to ten automatic recovery backups.
All 15 shipped presets include offline `Dwm-<preset>` application themes,
including `Dwm-dracula`, for Thunar and other native GTK 2/3/4 applications.
The system install places their files under `${DATADIR}/themes` (normally
`/usr/share/themes` with the supported installer); source updates install and
verify them too.
Qt applications using qt5ct or qt6ct receive the matching installed palette,
also listed in those tools from `${DATADIR}/qt5ct/colors` and
`${DATADIR}/qt6ct/colors`;
Alacritty and Kitty continue to receive the active terminal colors. Restart
Qt applications if they do not reload their platform theme dynamically.
These are dwm-titus palette adaptations of GTK's built-in widgets, not the
upstream third-party theme packages. Libadwaita and sandboxed applications may
follow only the light/dark preference rather than the custom palette.

Existing explicit `gtk_theme` values and Appearance personalization overrides
are preserved. Remove an explicit GTK theme setting to follow the bundled
preset automatically, or select a `Dwm-` theme in Appearance. The existing explicit `Nordic` selection remains supported; `Dwm-nord` is
also available offline. Existing installations need the supported source
installer once (`./install.sh --profile recommended`) to add the new system
file paths before subsequent updates can use Settings.
Maintainers regenerate assets with `python3 scripts/generate-app-themes.py`
after changing the shipped palettes.

Cursor theme changes in Settings take effect immediately across running X11
applications via `dwm-cursor-reload`.

See the [Configuration Guide](https://dwm.christitus.com/configuration.html)
and [Theming Guide](https://dwm.christitus.com/theming.html) for examples and
safe customization paths.

## Documentation

- [Installation](https://dwm.christitus.com/install.html)
- [Getting Started](https://dwm.christitus.com/getting-started.html)
- [Keybindings](https://dwm.christitus.com/keybinds.html)
- [Configuration](https://dwm.christitus.com/configuration.html)
- [Theming](https://dwm.christitus.com/theming.html)
- [Control Center](https://dwm.christitus.com/control-center.html)
- [Updates](https://dwm.christitus.com/updates.html)
- [Settings](https://dwm.christitus.com/settings.html)
- [How dwm-titus Works](https://dwm.christitus.com/patches.html)
- [Troubleshooting](https://dwm.christitus.com/troubleshooting.html)

The technical guide explains the project architecture, what dwm is, and how
the maintained enhancements fit together. You do not need to understand or
apply dwm patches to install and use the desktop.

## Troubleshooting

Control Center's **Check Dependencies** opens an interactive dependency check
and package repair in a terminal. System Health's dependency **Repair** opens
package repair directly, including optional tools reported by its scan. You can also run
`dwm-desktop-update install-dependencies`. It uses the trusted installed package
map, installs missing Ubuntu dependencies after administrator authorization and
apt transaction confirmation, and preserves desktop files, installation receipts,
and Update Center status. Finish or recover any active desktop update first.

**Settings -> System** separates read-only **Reload status** from confirmed
metadata refresh and package installation. Review all package changes, including
dependency additions and removals, before confirming. PackageKit owns
authorization and cancellation; closing Settings does not cancel an operation.
If discovery or recovery is incomplete, reload status and follow its guidance.

The same section provides confirmed account, password, printer, and software-source
tool launches. Missing tools or stale provider status disable only the affected
entry. Account and repository inventories remain read-only. A successful launch
does not mean administration inside the tool completed; authorize and confirm
those changes in the tool itself. Enter passwords only in the terminal prompt.

For timezone or system locale, **Load choices**, filter and select a reported
value, then **Review change**. Network time offers fixed enable/disable previews.
Review the complete preview before **Apply change**: a sent regional change
cannot be canceled. Cancel only dismisses the preview, and closing Settings does
not undo an action. An uncertain result requires fresh status and new confirmation,
not automatic retry. Locale changes apply to new sessions; log out manually when
ready. Synchronization status is labeled as the last read.
The panel and System Settings share one local clock. It is minute-level unless
seconds are turned on for the panel (Settings > Appearance or Control Center >
Bar Widgets); the Settings readout stays minute-level. A newly
reported timezone refreshes both displays without restarting Quickshell.

Start with the built-in diagnostic report:

```bash
dwm-diagnostics
```

You can also run **Control Center -> Quick Actions -> Self-Heal** to execute a
configured workstation repair script (`dwm-self-heal` on `$PATH` or referenced in
`${XDG_CONFIG_HOME:-$HOME/.config}/dwm-titus/self-heal.path`) inside an interactive
terminal with visible output and authorization prompts.

You can also open **Control Center -> System Health** for a graphical overview.
If the session does not start, run `startx` from a TTY to see its error output.
The [Troubleshooting Guide](https://dwm.christitus.com/troubleshooting.html)
covers common session, panel, terminal, theme, display, and NVIDIA issues.

If the problem remains, [open an issue](https://github.com/ChrisTitusTech/dwm-titus/issues)
and include the relevant diagnostic output. Review it first and remove any
private system information.

## AI assistance

Packaged customization and diagnosis skills, optional crash/hang diagnosis, and
agent setup are documented in [AI assistance](docs/AI-ASSIST.md). Open Settings >
AI assistant or run `dwm-agent setup`. Diagnosis preserves normal agent approvals.

## Contributing

Contributions are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) for the
development workflow and validation requirements, and report security issues
using [SECURITY.md](SECURITY.md).

The main repository check uses a managed workspace under `$HOME/tmp` and
removes it when the run finishes:

```bash
scripts/run-tests
```

Project requirements and active work are tracked in [SPEC.md](SPEC.md),
[ROADMAP.md](ROADMAP.md), and [TASKS.md](TASKS.md).

### Automatic time synchronization

The installer enables `systemd-timesyncd.service` only when no other time
provider (chrony, ntp, ntpsec, openntpd) is installed or active, and preserves an
explicit timesyncd mask. Check with `timedatectl status`.
