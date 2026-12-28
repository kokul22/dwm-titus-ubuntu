#!/usr/bin/env bash
# Ubuntu's notify-send AppArmor profile blocks GetCapabilities and action
# signals; the installer extends it through local/notify-send and uninstall
# removes only the file it manages.
set -euo pipefail

repo=$(
	unset CDPATH
	cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd
)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

sed -n '/^install_notify_send_apparmor_override() {$/,/^}$/p' "$repo/install.sh" >"$work/fn.sh"
grep -q apparmor_parser "$work/fn.sh"
grep -qx 'install_notify_send_apparmor_override' "$repo/install.sh"

info() { :; }
ok() { :; }
warn() { printf 'WARN %s\n' "$1" >>"$work/warnings"; }
sudo() { "$@"; }
# shellcheck disable=SC2034 # read by the sourced installer function
REPO_DIR=$repo
# shellcheck source=/dev/null
. "$work/fn.sh"

ubuntu_profile() {
	mkdir -p "$1/local"
	cat >"$1/notify-send" <<'PROFILE'
profile notify-send /usr/bin/notify-send {
    dbus (send)
        bus=session
        path=/org/freedesktop/Notifications
        interface=org.freedesktop.Notifications
        member={GetServerInformation,Notify},
    include if exists <local/notify-send>
}
PROFILE
}

# Without a notify-send profile (Debian) nothing is written.
export DWM_APPARMOR_DIR="$work/none"
install_notify_send_apparmor_override
test ! -e "$work/none"

# Ubuntu's restrictive profile receives the managed override.
export DWM_APPARMOR_DIR="$work/ubuntu"
ubuntu_profile "$DWM_APPARMOR_DIR"
install_notify_send_apparmor_override
cmp "$repo/config/apparmor/notify-send.local" "$DWM_APPARMOR_DIR/local/notify-send"
grep -q 'GetCapabilities' "$DWM_APPARMOR_DIR/local/notify-send"
grep -q 'ActionInvoked' "$DWM_APPARMOR_DIR/local/notify-send"
if command -v apparmor_parser >/dev/null 2>&1; then
	apparmor_parser -Q -K -I "$DWM_APPARMOR_DIR" "$DWM_APPARMOR_DIR/notify-send" 2>/dev/null ||
		apparmor_parser -Q -K "$DWM_APPARMOR_DIR/notify-send" 2>/dev/null || true
fi

# Reinstalling refreshes the managed file.
printf '# Managed by dwm-titus\nstale\n' >"$DWM_APPARMOR_DIR/local/notify-send"
install_notify_send_apparmor_override
cmp "$repo/config/apparmor/notify-send.local" "$DWM_APPARMOR_DIR/local/notify-send"

# An empty or comment-only local include is replaced.
printf '# Site-specific additions for notify-send\n\n' >"$DWM_APPARMOR_DIR/local/notify-send"
install_notify_send_apparmor_override
cmp "$repo/config/apparmor/notify-send.local" "$DWM_APPARMOR_DIR/local/notify-send"

# A user's own rules are never overwritten.
printf 'owner /tmp/x r,\n' >"$DWM_APPARMOR_DIR/local/notify-send"
install_notify_send_apparmor_override
grep -qx 'owner /tmp/x r,' "$DWM_APPARMOR_DIR/local/notify-send"
grep -q 'local changes' "$work/warnings"

# A profile that already allows the capability query is left alone.
export DWM_APPARMOR_DIR="$work/fixed"
ubuntu_profile "$DWM_APPARMOR_DIR"
sed -i 's/GetServerInformation,Notify/GetCapabilities,GetServerInformation,Notify/' "$DWM_APPARMOR_DIR/notify-send"
install_notify_send_apparmor_override
test ! -e "$DWM_APPARMOR_DIR/local/notify-send"

# Uninstall removes only the dwm-titus managed override.
stage="$work/stage"
mkdir -p "$stage/etc/apparmor.d/local"
cp "$repo/config/apparmor/notify-send.local" "$stage/etc/apparmor.d/local/notify-send"
make -C "$repo" --no-print-directory -s uninstall-files DESTDIR="$stage" DATADIR=/usr/share >/dev/null
test ! -e "$stage/etc/apparmor.d/local/notify-send"
printf 'owner /tmp/x r,\n' >"$stage/etc/apparmor.d/local/notify-send"
make -C "$repo" --no-print-directory -s uninstall-files DESTDIR="$stage" DATADIR=/usr/share >/dev/null
test -e "$stage/etc/apparmor.d/local/notify-send"

printf 'notify-send AppArmor actions override: install, refresh, preserve, uninstall PASS\n'
