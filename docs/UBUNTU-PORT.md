# Ubuntu port of dwm-titus

This fork keeps only the desktop environment from upstream
[ChrisTitusTech/dwm-titus](https://github.com/ChrisTitusTech/dwm-titus):
patched dwm, the Quickshell shell (panel, launcher, Control Center, Settings,
Update Center, System Health), and the managed scripts and configs. It targets
Ubuntu 25.04+ and its official flavours and derivatives (Qt 6.6+ is required by
Quickshell). It was developed on Ubuntu 26.04 LTS with GNOME 50/GDM 50.

## Removed

- Fedora ISO, kickstart files (`dwm-fedora*.ks`), compressed system image and
  image builder scripts (`scripts/image`, ISO tooling).
- RPM packaging (`packaging/`), DNF defaults (`config/dnf`,
  `scripts/dwm-dnf-defaults`).
- Fedora-only tests and image evidence (`docs/evidence`).

## Platform mapping

| Upstream (Fedora) | Ubuntu port |
| --- | --- |
| `ID=fedora` checks | `ID=ubuntu` or `ID_LIKE` containing `ubuntu` |
| `dnf install` | `apt-get update` once, then `apt-get install` (`DEBIAN_FRONTEND=noninteractive` when unattended) |
| `rpm -q`, `rpm -q --whatprovides` | `dpkg-query -W -f='${Status}'` |
| Fedora package names (`scripts/dwm-packages.sh fedora …`) | Ubuntu package names (`scripts/dwm-packages.sh ubuntu …`), every name checked against the Ubuntu archive |
| Fedora `quickshell` package | Built from source: `scripts/install-quickshell-ubuntu` (v0.3.2, `/usr/local`, crash handler off because Ubuntu lacks cpptrace) |
| `adw-gtk3` RPM | adw-gtk3 v6.5 release tarball installed into `/usr/share/themes` |
| RPM Fusion / COPR gaming | `--enable-ubuntu-gaming`: i386 architecture + multiverse; steam-installer, gamescope, gamemode, mangohud |
| DNFDragora (software sources) | Software & Updates (`software-properties-gtk`) on Ubuntu; Debian 13 has no such package, so the entry reports "The required administration command is not installed" |
| Quickshell build headers from `qt6-wayland-dev` | Also needs `qt6-wayland-private-dev` (Debian splits out the QtWaylandClient private headers); the package exists on Ubuntu too and is in the shared build profile |
| `wayland-protocols` new enough for Quickshell 0.3.2 | Debian 13 ships 1.44, which lacks `ext-background-effect`; `install-quickshell-ubuntu` fetches wayland-protocols 1.47 XML into its temporary build directory (nothing installed system-wide; override with `WAYLAND_PROTOCOLS_REF`) |
| Update Center native updates: `dnf upgrade` | `apt update` then `apt full-upgrade` in the update terminal; PackageKit previews via python3-apt |
| PackageKit security floor (Fedora build) | PackageKit ≥ 1.3.5, or a distro TOCTOU backport: Debian 13 `1.3.1-1+deb13u1`, Ubuntu `1.3.4-3ubuntu1` |
| Initial image update with DNF mirror measurement | Dormant unless `/var/lib/dwm-titus/initial-update/pending.json` exists; then `apt-get update` + interactive `full-upgrade` |
| System Health package audit: `dnf check` | `dpkg --audit` |
| Desktop self-updater tracking upstream GitHub | Tracks branch `main` of the source in `/etc/dwm-titus/source` (defaults to the install checkout; override with `make DWM_SOURCE=…`) |
| Display manager: LightDM enforced | Existing DM (GDM/SDDM/LightDM) kept; LightDM + Slick Greeter only if none is installed |

The Update Center system provider id is now `apt` (phase `apt-upgrade`); earlier
receipts using `fedora` / `fedora-dnf` are normalized on read so an interrupted
update can still be recovered after upgrading. User-facing labels follow
`/etc/os-release`.

## Limitations

- Quickshell links against private Qt APIs. Rebuild it after any Qt upgrade or
  release upgrade: `scripts/install-quickshell-ubuntu --force`.
- Ubuntu 24.04 LTS ships Qt 6.4.2, which is below Quickshell's Qt ≥ 6.6
  requirement and is not supported.
- Under GDM/SDDM, `dwm-i3lock` locks the screen visually but does not set
  systemd-logind `LockedHint`.
- On Ubuntu 26.04, `dwm-clipboard-observer` fails closed under non-dumpable
  same-UID ancestors (`systemd --user` with `CAP_CHECKPOINT_RESTORE`, or
  `sshd-session`). Real GDM/LightDM desktop logins work because the session
  worker boundary is `uid=0`.
- Building the Astro documentation site (`npm --prefix docs run build`) needs
  Node.js `>=22.23.4` (`astro@7.5.2`); Ubuntu 26.04's archive ships `22.22.1`.
- GNOME 50 has no GNOME-on-X11 session, but GDM still launches other X11
  sessions such as dwm.

## Ubuntu compatibility audit (second pass)

- Screen locking: light-locker only unlocks under LightDM. Under GDM or SDDM,
  `dwm-lock` uses i3lock and the Control Center runs `dwm-xss-locker`
  (xss-lock + i3lock) for idle and suspend locking. It reads the same
  `apps.light-locker` settings, so the Settings UI is unchanged. Force a backend
  with `DWM_LOCK_BACKEND=light-locker|i3lock`.
- Panel workspace clicks need `wmctrl`, which is now in the desktop profile.
- System Information > Security reports AppArmor when SELinux is absent and
  ufw when firewalld is not installed (`DWM_FIREWALL_UNIT` overrides).
- `nvidia-suspend-test.sh` understands Ubuntu's dracut/initramfs-tools images,
  `/usr/lib/modprobe.d`, driver-default PreserveVideoMemoryAllocations,
  `suspend_depth` on newer drivers, and the static nvidia-persistenced unit.
- `smartmontools` (Drive SMART health check) and `autorandr` (display
  profiles) are in the optional desktop profile.

## Debian support

Debian 13 "trixie" and newer, and derivatives that report `ID_LIKE=debian`
(without `ubuntu`), are detected as the `debian` family and share the Ubuntu
package map: every package name used by the installer exists in Debian 13
under the same name, which was checked against the trixie, trixie-backports
and forky archives.

| Ubuntu | Debian |
| --- | --- |
| `ID=ubuntu` / `ID_LIKE=ubuntu` | `ID=debian` / `ID_LIKE=debian` (`DISTRO_FAMILY=debian`) |
| Steam from `multiverse` via `add-apt-repository` | Steam (`steam-installer`) from `contrib`; the installer appends `contrib` to Debian archive sources in both deb822 (`*.sources`) and one-line (`sources.list`) formats, saving `*.dwm-titus.bak` backups |
| Gamescope in the main archive | Gamescope from `trixie-backports` on Debian 13 (skipped with a warning when not enabled), main archive on forky/sid |
| Quickshell always built from source | Debian's `quickshell` package when an enabled repository offers 0.3.0+, otherwise the same pinned source build |
| Software & Updates (`software-properties-gtk`) | Not packaged by Debian; the optional extra is skipped and Synaptic is used instead |

All gates that previously accepted only Ubuntu (installer, time sync, power
management, xscreensaver setup, AI-agent installer, System Health, Update
Center, desktop self-updater, initial update helper, system management)
accept Debian as well.

Verified in a Debian 13.8 (trixie) system: `install.sh --dry-run`, an
`apt-get install --simulate` of every required, recommended, Quickshell build,
terminal and LightDM package, the contrib enabling for both apt source
formats, and a real `install.sh --profile core` and `--profile full
--enable-gaming` run (exit 0, Quickshell 0.3.2 built from source). Expected
warnings on plain trixie: gamescope (needs trixie-backports) and
software-properties-gtk are skipped.
