#!/usr/bin/env bash
# install.sh releases only the unmodified Picom sample "glx" pin in a
# configuration it manages, so dwm-settings-picom's renderer policy applies.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
sed -n '/^release_picom_sample_backend() {/,/^}/p' "$ROOT/install.sh" |
	sed "s#\"/etc/xdg/picom.conf\"#\"$WORK/picom.conf\"#" >"$WORK/fn.sh"
grep -q release_picom_sample_backend "$WORK/fn.sh"
grep -Eq '^[[:space:]]release_picom_sample_backend$' "$ROOT/install.sh"
sudo() {
	if [[ $1 == install ]]; then
		shift
		while [[ $1 == -* ]]; do shift 2; done
		cp "$1" "$2"
	else
		"$@"
	fi
}
ok() { :; }
warn() { echo "WARN: $*" >&2; }
# shellcheck disable=SC1091
. "$WORK/fn.sh"
rule="  match = \"window_type = 'tooltip' && name != 'quickshell'\";"

printf 'backend = "glx"\n%s\n' "$rule" >"$WORK/picom.conf"
release_picom_sample_backend
grep -q '^# backend = "glx"  # dwm-titus:' "$WORK/picom.conf"
grep -q '^backend = "glx"' "$WORK/picom.conf.dwm-titus.bak"
before=$(cat "$WORK/picom.conf")
release_picom_sample_backend
[[ $(cat "$WORK/picom.conf") == "$before" ]]

rm -f "$WORK"/picom.conf*
printf 'backend = "glx"\n' >"$WORK/picom.conf"
release_picom_sample_backend
grep -qx 'backend = "glx"' "$WORK/picom.conf"

printf 'backend = "xrender"\n%s\n' "$rule" >"$WORK/picom.conf"
release_picom_sample_backend
grep -qx 'backend = "xrender"' "$WORK/picom.conf"
[[ ! -e $WORK/picom.conf.dwm-titus.bak ]]
echo "install picom backend release: ok"
