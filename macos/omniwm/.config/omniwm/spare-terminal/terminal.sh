#!/bin/bash
# usage: terminal.sh [open | start | reap]
#   open shows a terminal, start gets a spare ready, reap stops the ones whose window closed
# Starting alacritty takes most of the wait for a new terminal, so one always waits without a
# window. Every terminal still gets its own process: a crash takes down one window, not all.

ALACRITTY="/Applications/Nix Apps/Alacritty.app/Contents/MacOS/alacritty"
# <name>.sock is a running alacritty, <name>.used means it got its window
DIR="$HOME/.cache/spare-terminal"

alacritty() { "$ALACRITTY" "$@"; }
# anchored, or it also finds the pgrep of another reap running at the same time
pid_of() { pgrep -f "^$ALACRITTY --daemon --socket $DIR/$1.sock"; }
has_shell() { pgrep -P "$1" >/dev/null; }
stop() { kill "$1" 2>/dev/null; }

names() {
  local sock
  for sock in "$DIR"/*.sock; do
    sock=${sock##*/}
    [ "$sock" = "*.sock" ] || echo "${sock%.sock}"
  done
}

discard() {
  local pid
  pid=$(pid_of "$1") && stop "$pid"
  rm -f "$DIR/$1.sock"
  [ ! -d "$DIR/$1.used" ] || rmdir "$DIR/$1.used"
}

start_spare() {
  local name
  for name in $(names); do
    [ ! -e "$DIR/$name.used" ] && pid_of "$name" >/dev/null && return
  done
  # app nap throttles an app without windows, which makes an idle spare slower than no spare
  defaults write org.alacritty NSAppSleepDisabled -bool true
  # through open, so it isn't a child of omniwm, which stops its children on a config reload
  open -gna Alacritty --args --daemon --socket "$DIR/$$-$RANDOM.sock"
}

# fails when there is no spare
use_spare() {
  local name
  for name in $(names); do
    # mkdir only succeeds once, so two quick keypresses can't take the same spare
    mkdir "$DIR/$name.used" 2>/dev/null || continue
    # also fails for a spare that died, which is faster than looking for its process first
    alacritty msg --socket "$DIR/$name.sock" create-window --working-directory "$HOME" 2>/dev/null && return
    discard "$name"
  done
  return 1
}

reap() {
  local name pid age
  for name in $(names); do
    pid=$(pid_of "$name") || { discard "$name"; continue; }
    [ -e "$DIR/$name.used" ] || continue
    # a window that was only just asked for has no shell yet
    age=$(($(date +%s) - $(/usr/bin/stat -f %m "$DIR/$name.used")))
    [ "$age" -lt 5 ] || has_shell "$pid" || discard "$name"
  done
}

open_terminal() {
  use_spare || open -na Alacritty
  reap
  start_spare
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  mkdir -p "$DIR"
  case "${1:-open}" in
    open) open_terminal ;;
    start) reap; start_spare ;;
    # the shell outlives its window for a moment
    reap) sleep 1; reap ;;
  esac
fi
