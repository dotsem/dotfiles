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

check "background mode doesn't raise the app's old windows" "open|-gna|/A/My App.app|--args|--new-window" "$(opened com.brave.Browser background)"
check "background mode still shows a single-window app" "open|-a|/A/My App.app" "$(opened com.spotify.client background)"

# --- keeping new windows on the workspace they were opened from: a fake omniwm, state in files
# since the script reads it from subshells
sleep() { :; }
window() { printf '{"id":"%s","app":{"bundleId":"%s"},"workspace":{"rawName":"%s"}}' "$1" "$2" "$3"; }
omniwmctl() {
  case "$1 $2" in
    "query active-workspace") printf '{"result":{"payload":{"workspace":{"rawName":"%s"}}}}' "$(cat "$tmp/active")" ;;
    "query windows") printf '{"result":{"payload":{"windows":[%s]}}}' "$(cat "$tmp/windows")" ;;
    *) echo "$*" >>"$tmp/calls" ;;
  esac
}
# kept <bundle id> <workspace after opening> <windows after opening>; starts on 5, brave has b1 on 1
kept() {
  : >"$tmp/calls"
  echo 5 >"$tmp/active"
  window b1 com.brave.Browser 1 >"$tmp/windows"
  after_active=$2 after_windows=$3
  open() { echo "$after_active" >"$tmp/active"; echo "$after_windows" >"$tmp/windows"; return "${open_status:-0}"; }
  id=$1 open_here "/A/My App.app"
  status=$?
  paste -sd'|' - <"$tmp/calls"
  return $status
}
old=$(window b1 com.brave.Browser 1)
back="window move-to-workspace b2 5|workspace focus-name 5|window focus b2"
check "a window that jumped comes back" "$back" "$(kept com.brave.Browser 1 "$old,$(window b2 com.brave.Browser 1)")"
check "a window that stayed is left alone" "" "$(kept com.brave.Browser 5 "$old,$(window b2 com.brave.Browser 5)")"
check "only the view jumped" "workspace focus-name 5|window focus b2" "$(kept com.brave.Browser 1 "$old,$(window b2 com.brave.Browser 5)")"
check "another app's new window is not touched" "" "$(kept com.brave.Browser 1 "$old,$(window z1 dev.zed.Zed 1)")"
check "no new window: existing ones stay put" "" "$(kept com.brave.Browser 1 "$old")"
check "an app without windows can't jump" "" "$(kept dev.zed.Zed 1 "$old,$(window z1 dev.zed.Zed 1)")"
open_status=3 kept com.brave.Browser 1 "$old" >/dev/null
check "a failed open is reported" 3 $?

# --- fetching an app that only has its existing window
# fetched <bundle id> <windows>; starts on 5, prints omniwm calls and the open in order
fetched() {
  : >"$tmp/calls"
  echo 5 >"$tmp/active"
  echo "$2" >"$tmp/windows"
  open() { echo "open $1" >>"$tmp/calls"; }
  id=$1 open_here "/A/My App.app"
  paste -sd'|' - <"$tmp/calls"
}
ranked() { window "$1" "$2" "$3" | jq -c ".focusRank = $4"; }
check "the window comes here before the app is activated" "window move-to-workspace m1 5|open -a" \
  "$(fetched test.music "$(window m1 test.music 1)")"
check "a window that is already here isn't moved" "open -a" "$(fetched test.music "$(window m1 test.music 5)")"
check "of several windows only the last used one comes" "window move-to-workspace m2 5|open -a" \
  "$(fetched test.music "$(ranked m1 test.music 1 7),$(ranked m2 test.music 2 3)")"
check "a last used window that is here keeps the others in place" "open -a" \
  "$(fetched test.music "$(ranked m1 test.music 1 7),$(ranked m2 test.music 5 3)")"
check "a running browser opens its window in the background" "open -gna" \
  "$(fetched com.brave.Browser "$(window b1 com.brave.Browser 1)")"
check "a browser without windows comes to the front" "open -na" "$(fetched com.brave.Browser "")"

exit $fail
