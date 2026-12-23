#!/bin/bash
# run: bash tests/launcher.test.sh
source "$(dirname "$0")/../launcher.sh" || exit 1
fail=0
check() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: expected '$2', got '$3'"; fail=1; }; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- finding apps
mkdir -p "$tmp/apps/Zed.app/Contents/Helper.app" "$tmp/apps/Nix Apps/Alacritty.app" "$tmp/apps/not-an-app" "$tmp/real/Safari.app" "$tmp/apps/.Helper.app"
ln -s "$tmp/real/Safari.app" "$tmp/apps/Safari.app"
check "finds nested and linked apps, sorted, without helpers" \
  "Alacritty	$tmp/apps/Nix Apps/Alacritty.app
Safari	$tmp/apps/Safari.app
Zed	$tmp/apps/Zed.app" "$(list_apps "$tmp/apps")"
check "a missing folder doesn't hide the others" "Safari	$tmp/real/Safari.app" "$(list_apps "$tmp/missing" "$tmp/real")"
check "an app can be passed directly" "Safari	$tmp/real/Safari.app" "$(list_apps "$tmp/real/Safari.app")"

# --- opening apps: record the command instead of running it
open() { printf 'open'; printf '|%s' "$@"; }
osascript() { printf 'osascript'; }
bundle_id() { echo "$id"; }
opened() { id=$1 open_app "/A/My App.app" "$2"; }
check "brave gets a new window" "open|-na|/A/My App.app|--args|--new-window" "$(opened com.brave.Browser new)"
check "vscode gets a new window" "open|-na|/A/My App.app|--args|--new-window" "$(opened com.microsoft.VSCode new)"
check "alacritty gets a new instance" "open|-na|/A/My App.app" "$(opened org.alacritty new)"
check "finder gets a new window" "osascript" "$(opened com.apple.finder new)"
check "other apps are never duplicated" "open|-a|/A/My App.app" "$(opened com.spotify.client new)"
check "focus mode never makes a new window" "open|-a|/A/My App.app" "$(opened com.brave.Browser focus)"

exit $fail
