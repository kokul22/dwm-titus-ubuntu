<div align="center">
  <img alt="dwm-titus logo" src="./assets/branding/ctt-logo.png" />
  <h1>dwm-titus for Debian &amp; Ubuntu</h1>
  <p><strong>A fast, focused X11 desktop for Debian and Ubuntu, built for keyboard-driven work.</strong></p>
  <p>
    <a href="./docs/src/content/install.md">Documentation</a> |
    <a href="https://github.com/kokul22/dwm-titus-ubuntu/releases/latest">Latest release</a> |
    <a href="./CHANGELOG.md">Changelog</a> |
    <a href="./CONTRIBUTING.md">Contributing</a>
  </p>
</div>

![The dwm-titus desktop with its Quickshell panel](./dwm-titus-qs-4x.webp)

dwm-titus is a complete, lightweight X11 desktop with sensible defaults,
guided installation, and powerful customization. It is designed for people who
want a responsive keyboard-first workflow without having to assemble every
part themselves.

**dwm-titus for Debian & Ubuntu** is a port of
[Chris Titus Tech's dwm-titus](https://github.com/ChrisTitusTech/dwm-titus),
which is Fedora-only since v0.7.0. It installs only the desktop environment
(patched dwm, the Quickshell panel, Control Center and Settings, and the managed
scripts and configs) on an existing Debian or Ubuntu system with apt. The
Fedora ISO, Kickstart, DNF and RPM parts of upstream are not used. See
[docs/UBUNTU-PORT.md](docs/UBUNTU-PORT.md) for what changed.

Supported systems:

- **Debian 13 "trixie"** and newer (Qt 6.8), plus derivatives whose
  `/etc/os-release` reports `ID_LIKE=debian`.
- **Ubuntu 25.04** and newer (developed and tested on 26.04 LTS), every official
  flavour (Kubuntu, Xubuntu, Lubuntu, Ubuntu MATE, Ubuntu Budgie, Ubuntu
  Studio, ...), plus derivatives whose `/etc/os-release` reports
  `ID_LIKE=ubuntu`. Quickshell needs Qt 6.6 or newer, so 24.04-based systems
  (Qt 6.4) are not supported.

Both use the same installer and package names. Distribution differences:

- Quickshell: Ubuntu does not package it, so the installer builds the pinned
  release from source with `scripts/install-quickshell-ubuntu`. On Debian the
  archive package is used when an enabled repository offers 0.3.0 or newer
  (forky/sid, or `trixie-backports`); otherwise it is built from source too.
- Gaming (opt-in) enables the i386 architecture plus `multiverse` on Ubuntu or
  `contrib` on Debian, keeping a `*.dwm-titus.bak` copy of every apt source
  file it edits.
- Packages Debian does not carry are skipped (Software & Updates, and
  Gamescope on plain trixie, which is available from `trixie-backports`).

## What You Get

| Experience | What it includes |
| --- | --- |
| **A focused desktop** | Automatic window tiling, nine workspaces, fast keyboard navigation, multi-monitor support, and flexible fullscreen modes. |
| **Everyday essentials** | A polished panel with a keyboard layout switcher, application launcher, system tray, Control Center, Settings, notifications, screenshots, audio, brightness, and power controls. |
| **Easy discovery** | A searchable window overview across tags, an interactive keybind viewer, guided display setup, built-in diagnostics, workstation self-heal, and clear unsupported-feature reporting. |
| **Personal configuration** | Visual layout, per-tag gap and scale controls, optional floating titlebars, plus live-reloading hotkeys, themes, and window rules, with local configuration preserved across upgrades. |
| **Simple installation** | One installer for an existing Debian 13+ or Ubuntu 25.04+ (or Ubuntu flavour) system. |

> dwm-titus is an X11 desktop. A Wayland-native session is not currently part
> of the project scope.

## Install

```bash
git clone https://github.com/kokul22/dwm-titus-ubuntu.git ~/dwm-titus-ubuntu
cd ~/dwm-titus-ubuntu

./install.sh --dry-run --non-interactive --profile recommended
./install.sh --profile recommended
```

The dry run shows the dependency and installation plan before anything changes.
The installer requires an Ubuntu- or Debian-family `/etc/os-release` and `apt-get`,
preserves existing personal configuration, installs dependencies with apt,
builds and installs dwm, and installs Quickshell as described above.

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

### Uninstall

`install.sh` installs shared data under `/usr/share`, so pass the same
`DATADIR` when removing the system files:

```bash
cd ~/dwm-titus-ubuntu
sudo make uninstall DATADIR=/usr/share
```

This removes `dwm`, the helper commands in `/usr/local/bin`, the privileged
helpers, the X session entry, the bundled GTK/Qt themes and cursors, and
`/etc/dwm-titus/source`. It keeps your user configuration (`~/.config/dwm-titus`,
`~/.config/quickshell`, and other dotfiles), installed distro packages, and the
LightDM configuration (`/etc/lightdm/lightdm.conf` is backed up as
`lightdm.conf.dwm-titus.*.bak` when the installer changes it). Pick another
session at the login screen afterwards.

## Dependencies

See [Desktop Dependencies](docs/src/content/dependencies.md) for the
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

See the [Configuration Guide](docs/src/content/configuration.md)
and [Theming Guide](docs/src/content/theming.md) for examples and
safe customization paths.

## Documentation

- [Installation](docs/src/content/install.md)
- [Getting Started](docs/src/content/getting-started.md)
- [Keybindings](docs/src/content/keybinds.md)
- [Configuration](docs/src/content/configuration.md)
- [Theming](docs/src/content/theming.md)
- [Control Center](docs/src/content/control-center.md)
- [Updates](docs/src/content/updates.md)
- [Settings](docs/src/content/settings.md)
- [How dwm-titus Works](docs/src/content/patches.md)
- [Troubleshooting](docs/src/content/troubleshooting.md)

The technical guide explains the project architecture, what dwm is, and how
the maintained enhancements fit together. You do not need to understand or
apply dwm patches to install and use the desktop.

## Troubleshooting

Control Center's **Check Dependencies** opens an interactive dependency check
and package repair in a terminal. System Health's dependency **Repair** opens
package repair directly, including optional tools reported by its scan. You can also run
`dwm-desktop-update install-dependencies`. It uses the trusted installed package
map, installs missing Debian or Ubuntu dependencies after administrator authorization and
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
The [Troubleshooting Guide](docs/src/content/troubleshooting.md)
covers common session, panel, terminal, theme, display, and NVIDIA issues.

If the problem remains, [open an issue](https://github.com/kokul22/dwm-titus-ubuntu/issues)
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

## Credits and license

dwm-titus for Debian & Ubuntu is based on
[dwm-titus](https://github.com/ChrisTitusTech/dwm-titus) by Chris Titus Tech
and its contributors, which in turn builds on [dwm](https://dwm.suckless.org/)
from suckless.org. Desktop features, design and most of the code come from
upstream; this repository ports them to Debian and Ubuntu. It is distributed
under the same MIT/X Consortium license; see [LICENSE](LICENSE).
