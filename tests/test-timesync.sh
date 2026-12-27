#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir "$work/bin"
printf 'ID=debian\n' >"$work/os-release"
export DWM_TEST_MODE=1 DWM_OS_RELEASE="$work/os-release"
export PATH="$work/bin:$PATH" TIMESYNC_LOG="$work/log"
cat >"$work/bin/systemctl" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
printf '%s\n' "$*" >>"$TIMESYNC_LOG"
case "$1" in
is-enabled)
	unit=${@: -1}
	if [[ $unit == "${ENABLED_PROVIDER:-}" ]]; then exit 0; fi
	if [[ $unit == systemd-timesyncd.service && $* != *--quiet* ]]; then
		printf '%s\n' "${TIMESYNC_STATE:-disabled}"
	fi
	exit 1 ;;
is-active)
	if [[ ${LIVE_MANAGER:-0} == 0 ]]; then exit 0; fi
	[[ ${@: -1} == "${ACTIVE_PROVIDER:-}" ]] ;;
show)
	if [[ ${LIVE_MANAGER:-0} == 1 ]]; then printf '259\n'; fi
	# Like real systemctl in a chroot, success alone does not prove a manager.
	;;
enable | start) [[ ${FAIL_MUTATION:-0} == 0 ]] ;;
*) exit 2 ;;
esac
MOCK
cat >"$work/bin/sudo" <<'MOCK'
#!/usr/bin/env bash
set -euo pipefail
if [[ $1 == systemctl ]]; then
	[[ ( $2 == enable || $2 == start ) && $3 == systemd-timesyncd.service && $# == 3 ]]
	shift
	exec systemctl "$@"
fi
# Only the package index refresh and the timesyncd install may be elevated.
[[ "$*" == "apt-get update" || "$*" == "env DEBIAN_FRONTEND=noninteractive apt-get install -y systemd-timesyncd" ]]
printf 'sudo %s\n' "$*" >>"$TIMESYNC_LOG"
MOCK
cat >"$work/bin/dpkg-query" <<'MOCK'
#!/usr/bin/env bash
# Report systemd-timesyncd installed unless the case removes it.
[[ ${@: -1} == systemd-timesyncd && ${TIMESYNCD_INSTALLED:-1} == 0 ]] && exit 1
printf 'install ok installed'
MOCK
chmod +x "$work/bin/dpkg-query"
chmod +x "$work/bin/systemctl" "$work/bin/sudo"
run() {
	: >"$TIMESYNC_LOG"
	bash "$repo/scripts/configure-timesync.sh" >"$work/output" 2>&1
}
run
grep -Fxq 'enable systemd-timesyncd.service' "$TIMESYNC_LOG"
if grep -q '^start ' "$TIMESYNC_LOG"; then exit 1; fi
export LIVE_MANAGER=1
run
grep -Fxq 'start systemd-timesyncd.service' "$TIMESYNC_LOG"
run # repeated enable/start is safe and does not disable another provider
if grep -Eq '^(disable|stop|mask) ' "$TIMESYNC_LOG"; then exit 1; fi
for provider in chrony.service chronyd.service chronyd-restricted.service ntp.service ntpd.service ntpsec.service openntpd.service; do
	export ENABLED_PROVIDER=$provider
	run
	grep -Fxq "Preserving existing time synchronization provider: $provider" "$work/output"
	if grep -Eq '^(enable|start) ' "$TIMESYNC_LOG"; then exit 1; fi
	unset ENABLED_PROVIDER
	export ACTIVE_PROVIDER=$provider
	run
	grep -Fxq "Preserving existing time synchronization provider: $provider" "$work/output"
	if grep -Eq '^(enable|start) ' "$TIMESYNC_LOG"; then exit 1; fi
	unset ACTIVE_PROVIDER
done
for state in masked masked-runtime; do
	export TIMESYNC_STATE=$state
	run
	if grep -Eq '^(enable|start) ' "$TIMESYNC_LOG"; then exit 1; fi
done
unset TIMESYNC_STATE
export FAIL_MUTATION=1
if run; then
	echo 'Failed enablement must fail provisioning' >&2
	exit 1
fi
unset FAIL_MUTATION
# A missing timesyncd package is installed through apt before enablement.
export TIMESYNCD_INSTALLED=0
run
grep -Fxq 'sudo apt-get update' "$TIMESYNC_LOG"
grep -Fxq 'sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y systemd-timesyncd' "$TIMESYNC_LOG"
grep -Fxq 'enable systemd-timesyncd.service' "$TIMESYNC_LOG"
# An existing provider is preserved before any package is installed.
export ENABLED_PROVIDER=chrony.service
run
if grep -q 'apt-get' "$TIMESYNC_LOG"; then exit 1; fi
unset ENABLED_PROVIDER TIMESYNCD_INSTALLED
printf 'ID=ubuntu\n' >"$DWM_OS_RELEASE"
run
grep -Fxq 'enable systemd-timesyncd.service' "$TIMESYNC_LOG"
printf 'ID=linuxmint\nID_LIKE="ubuntu debian"\n' >"$DWM_OS_RELEASE"
run
printf 'ID=fedora\n' >"$DWM_OS_RELEASE"
if run; then
	echo 'Non-Debian-family provisioning must fail' >&2
	exit 1
fi
[[ ! -s $TIMESYNC_LOG ]]
"$repo/scripts/dwm-packages.sh" ubuntu provider-policy >/dev/null
printf 'Automatic time synchronization provisioning checks passed.\n'
