#!/usr/bin/env bash
# Ubuntu port: installed providers (packages or alternative commands) must be
# retained instead of being replaced by the default package.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin"
cat >"$work/bin/dpkg-query" <<'DPKG'
#!/bin/sh
package=$(eval "printf '%s' \"\${$#}\"")
case ":${DWM_TEST_CAPABILITIES:-}:" in *":$package:"*) printf 'install ok installed' ;; *) exit 1 ;; esac
DPKG
chmod +x "$work/bin/dpkg-query"
for tool in grep cut tr sort; do
	ln -s "$(command -v "$tool")" "$work/bin/$tool"
done
profile() {
	# shellcheck disable=SC2016 # Expand arguments inside the isolated Bash process.
	env PATH="$work/bin" DWM_TEST_CAPABILITIES="${1:-}" /usr/bin/bash -c '
        set -eu
        . "$1/scripts/dwm-packages.sh"
        DISTRO_FAMILY=ubuntu
        install_packages() { printf "%s\n" "$@"; }
        dwm_install_package_profile "$2"
    ' sh "$repo" "$2" 2>/dev/null
}
profile power-profiles-daemon desktop >"$work/power"
if grep -Fxq power-profiles-daemon "$work/power"; then
	printf 'Existing provider would be replaced\n' >&2
	exit 1
fi
profile xserver-xorg-core required >"$work/server"
if grep -Fxq xserver-xorg "$work/server"; then
	printf 'Existing provider would be replaced\n' >&2
	exit 1
fi
printf '#!/bin/sh\nexit 0\n' >"$work/bin/Xlibre"
chmod +x "$work/bin/Xlibre"
profile '' required >"$work/command"
if grep -Fxq xserver-xorg "$work/command"; then
	printf 'Existing provider would be replaced\n' >&2
	exit 1
fi
rm "$work/bin/Xlibre"
# Without an installed provider, do not silently omit required packages.
profile '' required >"$work/no-provider"
grep -Fxq xserver-xorg "$work/no-provider"
profile '' desktop >"$work/no-power"
grep -Fxq power-profiles-daemon "$work/no-power"
printf 'Shared package provider retention: PASS\n'
