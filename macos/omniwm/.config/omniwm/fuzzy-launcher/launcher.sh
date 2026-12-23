#!/bin/bash
# usage: launcher.sh [run | start | list | open <path> <new|focus>]
#   run shows or hides the panel, start only gets it ready in the background
# Spotlight-like app launcher, bound in init.luau. Unlike omniwm's palette, enter gives an app
# that supports it a new window instead of jumping to the running one.

# prints "name<tab>path" per app
list_apps() {
  local dir app name
  for dir in "$@"; do
    # depth 2 reaches Utilities and "Nix Apps"
    find "$dir" -maxdepth 2 -name '[!.]*.app' -prune 2>/dev/null
  done | while IFS= read -r app; do
    name=${app##*/}
    printf '%s\t%s\n' "${name%.app}" "$app"
  done | sort -fu
}

bundle_id() { /usr/bin/defaults read "$1/Contents/Info" CFBundleIdentifier 2>/dev/null; }

# open_app <path> <new|focus>
open_app() {
  if [ "$2" = focus ]; then
    open -a "$1"
    return
  fi
  # macos has no generic "new window", and open -n on an unlisted app can start a second
  # process on the same profile, so only apps known to handle it are listed
  case "$(bundle_id "$1")" in
    com.brave.Browser | com.google.Chrome | com.microsoft.VSCode) open -na "$1" --args --new-window ;;
    org.alacritty) open -na "$1" ;;
    com.apple.finder) osascript -e 'tell application "Finder"' -e 'make new Finder window' -e 'activate' -e 'end tell' ;;
    *) open -a "$1" ;;
  esac
}

# not on the PATH of apps started by launchd
omniwmctl() { /opt/homebrew/bin/omniwmctl "$@"; }

active_workspace() { omniwmctl query active-workspace | jq -r '.result.payload.workspace.rawName'; }

# windows_of <bundle id>: prints "id<tab>workspace" per window
windows_of() {
  omniwmctl query windows |
    jq -r --arg app "$1" '.result.payload.windows[] | select(.app.bundleId == $app) | "\(.id)\t\(.workspace.rawName)"'
}

# open_here <path>: open_app new, with the window on the workspace you're on.
# A running app is activated before its new window exists, so its old window gets focus. OmniWM
# follows that to the old window's workspace and puts the new one there. Fetch it back.
open_here() {
  local app home before id workspace
  app=$(bundle_id "$1")
  home=$(active_workspace)
  before=$(windows_of "$app")
  open_app "$1" new || return
  # nothing to jump to, or omniwm isn't running
  [ -n "$before" ] && [ -n "$home" ] || return 0

  # 5 seconds; an app that only focuses its existing window never gets a new one
  for _ in {1..50}; do
    while IFS=$'\t' read -r id workspace; do
      [[ -z $id || $before == *"$id"* ]] && continue
      [ "$workspace" = "$home" ] && [ "$(active_workspace)" = "$home" ] && return 0
      [ "$workspace" = "$home" ] || omniwmctl window move-to-workspace "$id" "$home"
      omniwmctl workspace focus-name "$home"
      omniwmctl window focus "$id"
      return
    done < <(windows_of "$app")
    sleep 0.1
  done
}

# prints the panel's path, compiling it first when a source changed and stopping the old one
build() {
  local dir bin="$HOME/.cache/fuzzy-launcher/fuzzy-launcher"
  dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
  if [ ! -x "$bin" ] || [ "$dir/panel.swift" -nt "$bin" ] || [ "$dir/search.swift" -nt "$bin" ]; then
    # build aside and move: a second keypress must not start a half-written binary
    /usr/bin/xcrun swiftc -O -parse-as-library "$dir/search.swift" "$dir/panel.swift" -o "$bin.$$" >&2 &&
      mv "$bin.$$" "$bin" || return
    pkill -x fuzzy-launcher
  fi
  echo "$bin"
}

# run [start]
run() {
  local bin cache="$HOME/.cache/fuzzy-launcher"
  mkdir -p "$cache"
  if ! bin=$(build 2>"$cache/build.log"); then
    osascript -e 'display notification "Build failed, see ~/.cache/fuzzy-launcher/build.log" with title "fuzzy-launcher"'
    return 1
  fi
  if [ "$1" = start ]; then
    pgrep -qx fuzzy-launcher || exec "$bin" "$0" --hidden
    return 0
  fi
  # already running: show or hide it
  pkill -USR1 -x fuzzy-launcher || exec "$bin" "$0"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  case "${1:-run}" in
    run | start) run "$1" ;;
    list) list_apps /Applications /System/Applications "$HOME/Applications" /System/Library/CoreServices/Finder.app ;;
    open) if [ "$3" = new ]; then open_here "$2"; else open_app "$2" "$3"; fi ;;
  esac
fi
