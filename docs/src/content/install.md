---
title: Installation
description: Install dwm-titus for Debian & Ubuntu onto an existing Debian 13+ or Ubuntu 25.04+ system.
navLabel: Installation
eyebrow: Start here
---

# Installation

> **dwm-titus for Debian & Ubuntu** installs the desktop onto an existing
> Debian 13 "trixie" (or newer) or Ubuntu 25.04 (or newer) system, including
> official Ubuntu flavours and derivatives whose `/etc/os-release` reports
> `ID_LIKE=debian` or `ID_LIKE=ubuntu`. Xorg is required.

This port has no ISO or image. Quickshell needs Qt 6.6 or newer, so
Ubuntu 24.04-based systems (Qt 6.4) are not supported. On Debian the installer
uses a packaged Quickshell 0.3.0+ (for example from `trixie-backports`) when an
enabled repository offers it; on Ubuntu it builds the pinned release from source
with `scripts/install-quickshell-ubuntu`.

## Dependencies

See [Desktop Dependencies](/dependencies.html) for a component-by-component
breakdown of the window manager, shell, services, applications, build tools,
and the differences between installation profiles.

## Manual Install

### 1. Clone the checkout

For a first-time source install:

```bash
git clone https://github.com/kokul22/dwm-titus-ubuntu.git
cd dwm-titus-ubuntu
```

If you already have a checkout, enter that directory instead of cloning again.
Run the remaining commands from it; a new terminal must `cd` into the checkout
first.

### 2. Dependencies

The supported dependency path is the installer because it resolves Debian and
Ubuntu package names from the shared map:

```bash
./install.sh --dry-run --non-interactive --profile core
./install.sh --profile recommended
```

Use `core` for the required build/X11/session packages, Alacritty, and media applications,
`recommended` for the complete everyday desktop, or `full` for optional extras
such as file-manager integration, wallpapers, and
display-manager setup. On x86_64, `full` can also install Steam,
Gamescope, GameMode, and MangoHud after repository approval.
Every profile includes GNOME Keyring and its PAM module for credential storage
and support for automatic unlock at password login. Unlock also requires the
display manager's PAM stack to load `pam_gnome_keyring.so` and matching account
and keyring passwords; installing the packages does not configure PAM services.
The installer separately asks before enabling the i386 architecture and the
`multiverse` (Ubuntu) or `contrib` (Debian) component for Steam, keeping a
`*.dwm-titus.bak` copy of every apt source file it edits. Gamescope comes from
the distribution (Debian trixie: `trixie-backports`). Declining skips the
gaming subset without affecting other full-profile extras.

### File manager

Fresh recommended/full accounts use `thunar.desktop` for folders. Core seeds
this association only when Thunar is already installed. Existing MIME
preferences are preserved. The upstream Path file manager is distributed only
as a Fedora COPR package and is not installed by this port; if you install it
yourself, select it with Settings > Default Applications or
`dwm-default-apps set-role file-manager pathfm.desktop`.

### 3. Build and synchronize

The installer above already builds and installs the desktop. For later source
changes, preserve an existing compile-time configuration and synchronize with:

```bash
test -f config.h || cp config.def.h config.h
./scripts/dev-sync-install.sh
```

For later source-checkout updates, run the same command so the binary,
installed helpers, managed Quickshell configuration, and data copy stay at one
revision. Run `./scripts/dev-sync-install.sh --check` after any requested
session restart to verify the active runtime.

### Automated Installer

```bash
./install.sh
```

The script requires a Debian- or Ubuntu-family `/etc/os-release` and `apt-get`
before handling dependency installation, font copying, display-manager
integration, or config placement. Every other operating-system identity is
rejected before changes are made.
Existing user configuration and `.xinitrc` files are preserved. Upgrades remove
the known legacy `dwm-graphical-session.service` and
`wm-graphical-session.service` early-start configuration so XDG applications
start only after the X11 display environment is available; customized user
units are disabled from early startup but otherwise preserved.

System files are installed with `sudo`, while configuration and data under the
user's XDG directories are installed as that user.

If an earlier root-run install left the default XDG parents owned by root, first
verify that none of them is a symbolic link, then repair only those parents and
rerun the installer:

```bash
xdg_parents=()
for path in "$HOME/.local" "$HOME/.local/share" "$HOME/.config"; do
    test ! -L "$path" || {
        printf 'Refusing symbolic link: %s\n' "$path" >&2
        exit 1
    }
    test -e "$path" || continue
    test -d "$path" || { printf 'Refusing non-directory: %s\n' "$path" >&2; exit 1; }
    xdg_parents+=("$path")
done
((${#xdg_parents[@]} == 0)) || sudo chown "$(id -u):$(id -g)" -- "${xdg_parents[@]}"
./install.sh
```

This repair is intentionally non-recursive so it does not change unrelated
user files.

Every profile defaults to Alacritty without Herdr. With the
explicit `--install-herdr` option, the repository downloads the official
`https://herdr.dev/install.sh` into an isolated staging directory and verifies
repository-pinned SHA-256 checksums for both that installer and its resulting
Herdr binary before copying it into `~/.local/bin`. A checksum mismatch or
network failure leaves Alacritty usable and reports the Herdr failure. When the
`codex` or `claude` command is already available, the helper also runs Herdr's
matching `integration install` command so native Codex and Claude Code sessions
can be restored. Integration failures are reported separately from binary
installation failures.

When matching vendor XDG entries exist for Picom, the polkit agent, or Light
Locker, the installer copies each entry to the user autostart directory and
adds only the dwm session exclusion. Original commands and vendor session
guards remain intact, no entry is created when the vendor entry is absent, and
existing user entries are preserved.

Installer package profiles are selected with `DWM_INSTALL_PROFILE`:

- `core`: required build packages, X11/session runtime, Alacritty, Celluloid, mpv,
  and sxiv. Fresh accounts receive Celluloid audio/video and sxiv image defaults
  for their advertised formats. Existing MIME preference files are preserved;
  change these in Settings > Defaults when updating an existing account. Herdr is
  skipped unless `--install-herdr` is provided.
- `recommended`: `core` plus the recommended desktop layer such as Quickshell,
  Picom, Feh, Dex, Thunar, fonts, theming, screenshot, audio, Bluetooth control and
  tray tools, brightness tools, Flatpak, the GTK desktop portal, PackageKit,
  AccountsService, CUPS, and `system-config-printer`. These
  system services are prerequisites for the planned Phase 6 Settings update,
  account-summary, and printer entry points. The profile also adds Flathub for
  the target user, installs Gear Lever as the default AppImage manager, installs
  the available Debian/Ubuntu GTK theme packages, and installs Nordic system-wide for
  the default Nord theme. Source-checkout synchronization does not infer this
  profile from independently installed programs. Existing installations must
  rerun the recommended or full installer to add the Phase 6 PackageKit,
  `python3-apt` binding, AccountsService, CUPS, and printer-tool packages.
- `full`: `recommended` plus optional extras such as Thunar SMB-share
  browsing, network tray utilities,
  wallpapers, and display-manager setup. x86_64 full installs also
  include Steam, Gamescope, and 64-bit and 32-bit GameMode and MangoHud support
  after separate repository approval (i386 plus `multiverse` on Ubuntu or
  `contrib` on Debian). It adds the invoking user to the `gamemode` group; log
  out and back in before using its privileged tuning helpers.

The default is `full` to preserve the historical automated installer behavior.
Existing source-checkout installations upgrading into Phase 6 should rerun
`./install.sh --profile recommended` (or `full`) to install the new system
management packages; a dry run previews the added packages first. The update
does not remove packages.
If `maim` is unavailable in the enabled apt repositories, the installer
skips that add-on instead of failing the desktop install and reports that the
screenshot hotkeys are unavailable.

For a minimal install:

```bash
DWM_INSTALL_PROFILE=core ./install.sh
```

The same profile can be selected with a flag:

```bash
./install.sh --profile core
```

Interactive runs print the resolved package plan before prompting. For CI,
packaging checks, or scripted validation, use the non-interactive flags:

```bash
./install.sh --dry-run --non-interactive --profile core
./install.sh --non-interactive --yes --profile recommended
./install.sh --non-interactive --yes --profile full --enable-gaming
```

Without `--enable-gaming`, unattended full installs skip
Steam, Gamescope, GameMode, and MangoHud rather than changing repository trust.

Herdr is skipped for every profile unless `--install-herdr` or
`DWM_INSTALL_HERDR=true` is provided. Its published Linux binaries support
x86_64 and aarch64. Installation alone does not change the terminal default;
set `DWM_HERDR=1` and run `dwm-terminal` to enter the optional workspace.
Herdr can also be installed or repaired separately:

```bash
install-herdr
install-herdr --force
```

Upgrades preserve an existing `hotkeys.toml`. If an earlier installer seeded
its `terminal` variable to `dwm-terminal`, set it to `alacritty` to adopt the
current direct-terminal default. The installer does not overwrite that
user-owned choice.

## Source Updates and Recovery

Settings > System offers **Desktop updates** above the Debian or Ubuntu
package updates. It checks `main` of the source in `/etc/dwm-titus/source`, detects stale managed files, and installs a confirmed update
with progress and recovery records. Existing installations use the source
procedure below once to install that support. See
[Desktop updates and recovery](https://github.com/kokul22/dwm-titus-ubuntu/blob/main/docs/DESKTOP-UPDATES.md) for the update
contract, restart behavior, and interrupted-operation recovery.

Before a source update, save the current checkout and user configuration. Run
this from the checkout as your regular user in Bash, with desktop settings
closed so they cannot change during the backup. Use a terminal in the desktop
session so its effective XDG roots are recorded:

```bash
repo_dir=$(pwd -P)
backup_dir=$(mktemp -d "$HOME/dwm-titus-backup.XXXXXX") || exit 1
chmod 700 "$backup_dir" || exit 1
tar -C "$repo_dir" -cpf "$backup_dir/source.tar" . || exit 1
state_home=${XDG_STATE_HOME:-$HOME/.local/state}
case "$state_home" in /*) ;; *) state_home=$HOME/.local/state ;; esac
printf 'export XDG_CONFIG_HOME=%q\nexport XDG_DATA_HOME=%q\nexport XDG_STATE_HOME=%q\n' \
    "${XDG_CONFIG_HOME:-$HOME/.config}" "${XDG_DATA_HOME:-$HOME/.local/share}" "$state_home" \
    >"$backup_dir/xdg.env"
python3 - "$backup_dir/theme-paths.nul" "$repo_dir/config.h" "${XDG_CONFIG_HOME:-$HOME/.config}" \
    "$HOME/.xinitrc" "$HOME/.gtkrc-2.0" "${XDG_DATA_HOME:-$HOME/.local/share}/applications" \
    >"$backup_dir/user-paths.nul" <<'PYTHON' || exit 1
import os
import sys

def archive_paths(roots):
    pending = [os.path.abspath(p) for p in roots if os.path.lexists(p)]
    seen = set()
    while pending:
        original = pending.pop()
        # Retain a final symlink as an entry and archive its writable target.
        path = os.path.join(os.path.realpath(os.path.dirname(original)), os.path.basename(original))
        if path in seen:
            continue
        seen.add(path)
        if os.path.islink(path):
            target = os.path.realpath(path)
            if not os.path.exists(target) or not os.access(target, os.W_OK):
                sys.exit("Back up this missing or read-only link target separately: " + path)
            pending.append(target)
        elif os.path.isdir(path):
            pending.extend(entry.path for entry in os.scandir(path))
    return seen

def manifest(paths):
    return b"".join(os.fsencode(p.lstrip("/")) + b"\0" for p in sorted(paths))

config_root = sys.argv[3]
theme_roots = [os.path.join(config_root, name) for name in
               ("alacritty", "kitty", "dwmterm", "gtk-3.0", "gtk-4.0", "qt5ct", "qt6ct")]
theme_paths = archive_paths(theme_roots + [sys.argv[5]])
managed_shell = os.path.realpath(os.path.join(config_root, "quickshell"))
if any(os.path.commonpath([path, managed_shell]) == managed_shell for path in theme_paths):
    sys.exit("A theme path targets managed Quickshell; back it up separately before updating")
with open(sys.argv[1], "wb") as output:
    output.write(manifest(theme_paths))
sys.stdout.buffer.write(manifest(archive_paths(sys.argv[2:])))
PYTHON
tar -C / --null --no-recursion -cpf "$backup_dir/user.tar" \
    -T "$backup_dir/user-paths.nul" || exit 1
tar -C / --null --no-recursion -cpf "$backup_dir/themes.tar" \
    -T "$backup_dir/theme-paths.nul" || exit 1
printf 'Recovery backup: %s\n' "$backup_dir"
```

The source archive includes your `config.h` and Git state. Keep the backup
private: application configuration can contain credentials. This backs up
source and configuration, not system packages or all personal data. The user
archive records the effective XDG paths, symlink layout, and the contents of
referenced writable targets, including dotfiles outside the checkout. A missing
or read-only link target stops the recipe; resolve it or back it up separately
before updating. Keep the XDG parent-directory layout unchanged during recovery. The separate
`themes.tar` archive captures existing GTK2, GTK3/4, Qt5/6, Dwmterm, Alacritty, and Kitty
configuration and writable symlink targets for selective post-install restoration.
It does not include the managed Quickshell tree. Theme preferences held by running
services or D-Bus are outside this file backup; close the session as instructed.

For a clean tracked checkout, update and synchronize the installed files:

```bash
git status --short
git pull --ff-only || exit 1
./install.sh --non-interactive --yes --profile recommended || exit 1
./scripts/dev-sync-install.sh
```

Resolve local source changes before pulling. The installer preserves existing
user TOML files, `config.h`, and `.xinitrc`. It reapplies theme integration
keys in GTK/Qt and terminal configuration while preserving unrelated values. It
replaces the managed Quickshell directory to match the installed helpers.
Log out and select dwm again, then run:

```bash
./scripts/dev-sync-install.sh --check
dwm-diagnostics
```

If an update is interrupted, retain its log and rerun the same installer and
synchronization commands after fixing the reported cause. Do not interrupt an
active apt or dpkg transaction as a recovery technique. If the desktop is unusable,
switch to a TTY with Ctrl+Alt+F3 and log in as the same user.

To restore a backup, set `backup_dir` to the exact path printed above. Close the
desktop session first. The following restores the saved configuration and link targets over their
recorded paths and builds the saved source in a separate directory, leaving the
failed checkout available for inspection:

```bash
test -f "$backup_dir/source.tar" && test -f "$backup_dir/user.tar" \
    && test -f "$backup_dir/themes.tar" || exit 1
restore_dir=$(mktemp -d "$HOME/dwm-titus-restored.XXXXXX") || exit 1
tar -C "$restore_dir" -xpf "$backup_dir/source.tar" || exit 1
tar -C / --keep-directory-symlink -xpf "$backup_dir/user.tar" || exit 1
source "$backup_dir/xdg.env"
cd "$restore_dir" || exit 1
./install.sh --non-interactive --yes --profile recommended || exit 1
./scripts/dev-sync-install.sh || exit 1
# Keep the next startup's automatic theme apply from rewriting restored files.
# This uses the same source-hash suppression as Settings theme rollback.
state_home=${XDG_STATE_HOME:-$HOME/.local/state}
case "$state_home" in /*) ;; *) state_home=$HOME/.local/state ;; esac
appearance_state=$state_home/dwm-titus/appearance
mkdir -p -- "$appearance_state" || exit 1
chmod 700 -- "$appearance_state" || exit 1
theme_hash=$(sha256sum -- "$XDG_CONFIG_HOME/dwm-titus/themes.toml") || exit 1
suppression=$(umask 077; mktemp "$appearance_state/.integration-suppress.XXXXXX") || exit 1
printf '%s\n' "${theme_hash%% *}" >"$suppression" || exit 1
mv -f -- "$suppression" "$appearance_state/integration-suppress" || exit 1
# Reapply saved files after installation; managed Quickshell is excluded.
tar -C / --keep-directory-symlink -xpf "$backup_dir/themes.tar" || exit 1
```

Log in again and run `./scripts/dev-sync-install.sh --check` from the restored
checkout. The suppression marker prevents automatic integration-file writes
while `themes.toml` has the restored hash, including on first login; it does not
freeze dwm's runtime theme. Selecting a theme in Settings, changing the theme
source, or manually running `theme-apply.sh` can replace the restored integration
values again. To explicitly resume automatic convergence without changing the
source, remove `$appearance_state/integration-suppress` (reconstruct that path
from the recovery block in a new shell). Keep both directories until runtime
verification passes. This procedure does not downgrade packages, remove files created after the backup, or
undo external service and firmware changes. Package update recovery is a
separate operation in Settings; follow its recorded transaction guidance.

## Starting dwm

**Display manager** (SDDM, GDM, LightDM): log out and select **dwm** from the session list.

When the interactive installer runs inside an active X11 session, it offers
the `dwm-display-setup` wizard after installation. The wizard previews the
chosen resolution and multi-monitor layout, then installs a backed-up Xorg
fragment. Installations run from a TTY or in non-interactive mode defer this
step; after the first X11 login, run:

```bash
dwm-display-setup
```

The installed Settings display provider is machine-oriented. Its actions are:

```text
dwm-settings-display discover
dwm-settings-display watch
dwm-settings-display save NAME SPEC...
dwm-settings-display preview TOKEN SECONDS SPEC...
dwm-settings-display preview-profile TOKEN SECONDS NAME
dwm-settings-display keep TOKEN [NAME]
dwm-settings-display revert TOKEN
dwm-settings-display preview-status [TOKEN]
dwm-settings-display install-profile NAME
dwm-settings-display rollback-system
```

Discovery and live previews require `xrandr`, and the hotplug watch requires
`udevadm`. Persistent install and rollback additionally require `pkexec` plus
the root-owned helper installed at `${PREFIX}/libexec/dwm-titus/`. Profiles are
stored under
`${XDG_CONFIG_HOME:-$HOME/.config}/dwm-titus/display-profiles/`. No move is
needed for profiles created by `dwm-display-profile`, which uses the same
directory. If `DWM_DISPLAY_PROFILE_DIR` previously pointed elsewhere, either
keep that environment override or move those `.conf` files into the default
directory before using Settings.

The input provider exposes the corresponding session actions:

```text
dwm-settings-input discover
dwm-settings-input watch
dwm-settings-input watch-apply
dwm-settings-input apply-saved
dwm-settings-input preview TOKEN SECONDS DEVICE SETTING VALUE
dwm-settings-input keep TOKEN
dwm-settings-input revert TOKEN
dwm-settings-input preview-status [TOKEN]
dwm-settings-input reset DEVICE SETTING
```

Input discovery and per-device actions require `xinput`; keyboard layout and
modifier operations also require `setxkbmap`; session-wide XKB accessibility
controls require `xkbset`; stable hardware identity and hotplug watching use
`udevadm`, and the session watcher uses `flock` from `util-linux` to prevent
duplicate replay workers. Kept values default to
`${XDG_CONFIG_HOME:-$HOME/.config}/dwm-titus/input-settings.conf`. Set
`DWM_INPUT_SETTINGS_FILE` to use a different file. The normal session startup
invokes `apply-saved` idempotently and runs `watch-apply` to debounce input
hotplug events before replaying saved values for returning devices.

**startx:**
```bash
startx
```

The installer creates `.xinitrc` from the project template when the file is
missing and preserves an existing file. dwm launches the project's
`scripts/autostart.sh`, which applies the saved power and locking policy,
disables screen blanking and DPMS by default, starts the configured Quickshell
panel, and activates XDG autostart. For `startx`, the shipped template runs dwm
under `dbus-run-session`. If the login path already creates a user D-Bus
session, a custom `.xinitrc` can use `exec dwm` instead.

## Minimal Session Profile

The minimal supported profile is useful for lean Debian or Ubuntu systems, recovery
sessions, and minimal-profile qualification. It keeps only:

- an X11 server and either a display-manager session or `startx`
- D-Bus session support
- `dwm`
- Alacritty as the default terminal, with `dwm-terminal` available to delegated
  tools that require fallback selection
- required X11 helpers used by core startup and display commands, such as
  `xrandr`, `xset`, and `xsetroot`

Quickshell, Picom, Feh, Dex, a polkit agent, screenshot tools, wallpapers, tray
utilities, and audio or brightness helpers are optional in this profile.
Missing optional components should appear as degraded features in
`dwm-diagnostics`, not as session-fatal failures.

For `startx`, a minimal `.xinitrc` can be:

```sh
#!/bin/sh
xset s off
xset -dpms
xsetroot -cursor_name left_ptr
exec dbus-run-session dwm
```

If the login path already creates a user D-Bus session, use `exec dwm`
instead of wrapping it with `dbus-run-session`.

After installation, verify the profile with:

```bash
dwm-diagnostics
dwm-terminal --print-command
```

`dwm-diagnostics` must report zero required failures before treating the
minimal profile as ready. Optional degraded features can remain unresolved.
The default binding opens Alacritty directly. A plain `dwm-terminal` also opens
the selected emulator directly unless `DWM_HERDR=1` explicitly enables Herdr.
Commands such as `dwm-terminal -e sh -c 'command'` always bypass Herdr.

### Flatpak prerequisites

Recommended and full installs install the distribution `flatpak` package before
configuring the official Flathub remote for the target user. Gear Lever
setup verifies the remote matching an existing app, or prepares the user remote
before a new installation. Preinstalled system apps use the existing system
remote. Repeated
setup preserves existing apps and remotes; an unreadable, disabled, or conflicting
Flathub remote stops dependent installs with an error.

After resolving a setup failure, retry `scripts/install-gearlever` from the
source checkout. To prepare the user remote independently, run
`scripts/dwm-flatpak-setup --user`. If Flatpak is missing, rerun
`./install.sh --profile recommended` first.
