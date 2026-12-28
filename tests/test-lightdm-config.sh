#!/usr/bin/env bash
set -euo pipefail

repo=$(
	unset CDPATH
	cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd
)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

fedora_stage="$work/fedora"

make -C "$repo/lightdm" --no-print-directory \
	DESTDIR="$fedora_stage" \
	LIGHTDM_SEAT_SECTION='Seat:*' \
	LIGHTDM_GREETER_SESSION=slick-greeter \
	LIGHTDM_SESSION_WRAPPER= \
	LIGHTDM_LOGIND_CHECK=true \
	install >/dev/null
cat >"$work/fedora.expected" <<'CONF'
[LightDM]
logind-check-graphical=true

[Seat:*]
greeter-session=slick-greeter
user-session=dwm
CONF
cmp -s "$work/fedora.expected" "$fedora_stage/etc/lightdm/lightdm.conf"

grep -Fqx 'xft-dpi=96' "$fedora_stage/etc/lightdm/slick-greeter.conf"
grep -Fqx 'activate-numlock=false' "$fedora_stage/etc/lightdm/slick-greeter.conf"


# install.sh must not point an existing LightDM at a greeter that is not
# installed (it breaks the login screen and light-locker).
grep -Fq 'install_optional_package slick-greeter' "$repo/install.sh"
awk '/^if \[\[ \$currentdm == "lightdm" \]\]; then/{f=1} f&&/install_lightdm_config$/{print; exit}' "$repo/install.sh" | grep -q .
awk '/^if \[\[ \$currentdm == "lightdm" \]\]; then/{f=1} f&&/if slick_greeter_installed; then/{ok=1} f&&/install_lightdm_config$/{exit !ok}' "$repo/install.sh"

printf 'LightDM config rendering: PASS\n'
