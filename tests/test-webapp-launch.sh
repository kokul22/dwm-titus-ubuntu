#!/usr/bin/env bash

set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/bin" "$work/home/.local/share/applications"

cat >"$work/bin/xdg-settings" <<'EOF'
#!/bin/sh
[ "${DWM_TEST_XDG_FAIL:-0}" != 1 ] || exit 1
printf '%s\n' "${DWM_TEST_BROWSER_DESKTOP:-helium.desktop}"
EOF

cat >"$work/bin/dwm-quickshell-launcher" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"${DWM_TEST_NATIVE_LOG:?}"
EOF

cat >"$work/bin/test-browser" <<'EOF'
#!/bin/sh
printf '%s\n' "$*" >>"${DWM_TEST_BROWSER_LOG:?}"
EOF

chmod +x \
	"$work/bin/xdg-settings" \
	"$work/bin/dwm-quickshell-launcher" \
	"$work/bin/test-browser"
ln -s "$work/bin/test-browser" "$work/bin/test browser"

cat >"$work/home/.local/share/applications/helium.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Test Browser
Exec=$work/bin/test-browser %U
EOF

cat >"$work/home/.local/share/applications/brave-quoted.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Quoted Test Browser
Exec="$work/bin/test browser" %U
EOF

cat >"$work/home/.local/share/applications/brave-escaped.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Escaped Test Browser
Exec=$work/bin/test\\ browser %U
EOF

cat >"$work/home/.local/share/applications/brave-wrapper.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Wrapped Test Browser
Exec=flatpak run com.example.Browser %U
EOF

run_webapp() {
	HOME="$work/home" \
		PATH="$work/bin:/usr/bin:/bin" \
		DWM_TEST_NATIVE_LOG="$work/native.log" \
		DWM_TEST_BROWSER_LOG="$work/browser.log" \
		"$repo_dir/scripts/webapp-launch" "$@"
}

run_webapp https://chatgpt.com
grep -Fqx 'launch-chatgpt' "$work/native.log"
test ! -e "$work/browser.log"

run_webapp https://chatgpt.com/
test "$(grep -Fxc 'launch-chatgpt' "$work/native.log")" -eq 2
test ! -e "$work/browser.log"

run_webapp https://chatgpt.com --incognito
grep -Fqx -- '--app=https://chatgpt.com --incognito' "$work/browser.log"
test "$(grep -Fxc 'launch-chatgpt' "$work/native.log")" -eq 2

DWM_CHATGPT_WEB_FALLBACK=1 run_webapp https://chatgpt.com --new-window
grep -Fqx -- '--app=https://chatgpt.com --new-window' "$work/browser.log"
test "$(grep -Fxc 'launch-chatgpt' "$work/native.log")" -eq 2

# A partial installation without the native-first helper still opens the web app.
mv "$work/bin/dwm-quickshell-launcher" "$work/dwm-quickshell-launcher.disabled"
run_webapp https://chatgpt.com/
grep -Fqx -- '--app=https://chatgpt.com/' "$work/browser.log"
mv "$work/dwm-quickshell-launcher.disabled" "$work/bin/dwm-quickshell-launcher"

run_webapp https://example.com --incognito
grep -Fqx -- '--app=https://example.com --incognito' "$work/browser.log"

DWM_TEST_XDG_FAIL=1 run_webapp https://example.net
grep -Fqx -- '--app=https://example.net' "$work/browser.log"

DWM_TEST_BROWSER_DESKTOP=brave-quoted.desktop run_webapp https://quoted.example
grep -Fqx -- '--app=https://quoted.example' "$work/browser.log"

DWM_TEST_BROWSER_DESKTOP=brave-escaped.desktop run_webapp https://escaped.example
grep -Fqx -- '--app=https://escaped.example' "$work/browser.log"

run_webapp file:///home/user/dashboard.html
grep -Fqx -- '--app=file:///home/user/dashboard.html' "$work/browser.log"

run_webapp mailto:user@example.com
grep -Fqx -- '--app=mailto:user@example.com' "$work/browser.log"

if DWM_TEST_BROWSER_DESKTOP=brave-wrapper.desktop \
	run_webapp https://wrapped.example 2>"$work/wrapper.err"; then
	printf 'webapp-launch accepted a browser wrapper command.\n' >&2
	exit 1
fi
grep -Fq 'unsupported browser wrapper' "$work/wrapper.err"

# Without Helium, Debian/Ubuntu Chromium is the next web-app browser.
mv "$work/home/.local/share/applications/helium.desktop" "$work/home/.local/share/applications/chromium.desktop"
DWM_TEST_BROWSER_DESKTOP=firefox.desktop run_webapp https://chromium.example
grep -Fqx -- '--app=https://chromium.example' "$work/browser.log"
DWM_TEST_BROWSER_DESKTOP=chromium.desktop run_webapp https://default-chromium.example
grep -Fqx -- '--app=https://default-chromium.example' "$work/browser.log"
mv "$work/home/.local/share/applications/chromium.desktop" "$work/home/.local/share/applications/unused.desktop"

# Ubuntu's Chromium snap entry wraps the launcher in `env VAR=value`.
mkdir -p "$work/snap-apps" "$work/snap-bin"
cp "$work/bin/test-browser" "$work/snap-bin/chromium"
cat >"$work/snap-apps/chromium_chromium.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=Chromium
Exec=env BAMF_DESKTOP_FILE_HINT=/var/lib/snapd/desktop/applications/chromium_chromium.desktop $work/snap-bin/chromium %U
EOF
export DWM_SNAP_APPLICATIONS_DIR="$work/snap-apps" DWM_SNAP_BIN_DIR="$work/snap-bin"
DWM_TEST_BROWSER_DESKTOP=firefox_firefox.desktop run_webapp https://snap-chromium.example
grep -Fqx -- '--app=https://snap-chromium.example' "$work/browser.log"
DWM_TEST_BROWSER_DESKTOP=chromium_chromium.desktop run_webapp https://snap-default.example
grep -Fqx -- '--app=https://snap-default.example' "$work/browser.log"
# Only the snap launcher directory is trusted after the env assignments.
sed -i "s|$work/snap-bin/chromium|$work/not-snap/chromium|" "$work/snap-apps/chromium_chromium.desktop"
if DWM_TEST_BROWSER_DESKTOP=chromium_chromium.desktop \
	run_webapp https://snap-escape.example 2>"$work/snap.err"; then
	printf 'webapp-launch accepted a non-snap launcher behind env.\n' >&2
	exit 1
fi
grep -Fq 'unsupported snap browser Exec line' "$work/snap.err"
rm -rf "$work/snap-apps"

system_chromium=0
for candidate in helium chromium google-chrome brave-browser; do
	[[ -f /usr/share/applications/$candidate.desktop ]] && system_chromium=1
done
if [[ $system_chromium == 0 ]]; then
	if DWM_TEST_BROWSER_DESKTOP=firefox.desktop run_webapp https://none.example 2>"$work/none.err"; then
		printf 'webapp-launch succeeded without a Chromium-based browser.\n' >&2
		exit 1
	fi
	grep -Fq 'no Chromium-based browser found' "$work/none.err"
fi
mv "$work/home/.local/share/applications/unused.desktop" "$work/home/.local/share/applications/helium.desktop"

if run_webapp 2>"$work/missing.err"; then
	printf 'webapp-launch accepted a missing URL.\n' >&2
	exit 1
fi
grep -Fq 'usage: webapp-launch URL' "$work/missing.err"

for invalid_url in '' chatgpt.com 'https://' 'https:///' 'https://chatgpt.com/bad path'; do
	if run_webapp "$invalid_url" 2>"$work/invalid.err"; then
		printf 'webapp-launch accepted invalid URL: %s\n' "$invalid_url" >&2
		exit 1
	fi
	grep -Fq 'invalid web app URL' "$work/invalid.err"
done

grep -Fq 'DWM_CHATGPT_WEB_FALLBACK=1 webapp-launch https://chatgpt.com' \
	"$repo_dir/scripts/dwm-quickshell-launcher"

printf 'Legacy ChatGPT web-app compatibility: PASS\n'
