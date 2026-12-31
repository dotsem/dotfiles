#!/bin/bash
# run: bash tests/terminal.test.sh
source "$(dirname "$0")/../terminal.sh" || exit 1
fail=0
check() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: expected '$2', got '$3'"; fail=1; }; }

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# --- finding a process: a parallel reap has the socket in its own command line too
DIR=$tmp
bash -c 'sleep 3; :' reap --daemon --socket "$tmp/a.sock" &
sleep 0.2
check "a process that only mentions the socket isn't the terminal" "" "$(pid_of a)"
kill $!

# --- fake processes: a file per running spare in $tmp/alive, its content the number of shells
open() { case "$*" in *--daemon*) echo "start spare" ;; *) echo "open $*" ;; esac >>"$tmp/calls"; }
alacritty() { # msg --socket <sock> create-window ...
  local name=${3##*/}
  name=${name%.sock}
  [ -e "$tmp/alive/$name" ] || return 1 # nobody listens
  echo "window in $name" >>"$tmp/calls"
  [ ! -e "$tmp/refuse" ]
}
defaults() { shift; echo "$*, $(grep -c 'start spare' "$tmp/calls") started" >"$tmp/defaults"; }
pid_of() { [ -e "$tmp/alive/$1" ] && echo "$1"; }
has_shell() { [ "$(cat "$tmp/alive/$1")" -gt 0 ]; }
stop() { echo "stop $1" >>"$tmp/calls"; rm -f "$tmp/alive/$1"; }

reset() { rm -rf "${tmp:?}"/*; DIR=$tmp/state; mkdir -p "$DIR" "$tmp/alive"; : >"$tmp/calls"; }
# spare <name> <shells>; used <name> <shells> <seconds since it got its window>
spare() { : >"$DIR/$1.sock"; echo "$2" >"$tmp/alive/$1"; }
used() { spare "$1" "$2"; mkdir "$DIR/$1.used"; touch -t "$(date -r $(($(date +%s) - $3)) +%Y%m%d%H%M.%S)" "$DIR/$1.used"; }
calls() { paste -sd'|' - <"$tmp/calls"; }

reset; spare a 0; open_terminal
check "a waiting spare gets the window, and a new one starts" "window in a|start spare" "$(calls)"

reset; open_terminal
check "no spare: a normal terminal" "open -na Alacritty|start spare" "$(calls)"

reset; spare a 0; touch "$tmp/refuse"; open_terminal
check "a spare that refuses: a normal terminal" "window in a|stop a|open -na Alacritty|start spare" "$(calls)"
check "a spare that refuses leaves nothing behind" "" "$(ls "$DIR")"

reset; spare a 0; mkdir "$DIR/a.used"; open_terminal
check "a spare another keypress took isn't used twice" "open -na Alacritty|start spare" "$(calls)"

reset; : >"$DIR/dead.sock"; spare live 0; open_terminal
check "a socket left by a crash is skipped" "window in live|start spare" "$(calls)"

reset; start_spare
check "app nap is off before the spare starts" "org.alacritty NSAppSleepDisabled -bool true, 0 started" "$(cat "$tmp/defaults")"

reset; spare a 0; start_spare
check "one spare is enough" "" "$(calls)"
reset; used a 1 60; start_spare
check "a terminal in use is no spare" "start spare" "$(calls)"

reset; used closed 0 60; used busy 1 60; used new 0 0; spare a 0; reap
check "only stops terminals whose shell is gone" "stop closed" "$(calls)"
check "a closed terminal leaves nothing behind" "a.sock busy.sock busy.used new.sock new.used" "$(ls "$DIR" | xargs)"

exit $fail
