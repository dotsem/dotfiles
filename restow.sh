#!/usr/bin/env bash
# Restow dotfiles packages into $HOME.
# usage: [SKIP="bash ..."] ./restow.sh [-n] [profile...]   (default profiles: shared linux)
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
dry=()
if [[ ${1:-} == -n ]]; then dry=(-n); shift; fi
profiles=("$@")
[[ ${#profiles[@]} -gt 0 ]] || profiles=(shared linux)

# links left behind by older layouts (broken, or pointing at a top-level package dir)
while IFS= read -r -d '' link; do
  target=$(readlink "$link")
  case $target in
    *.dotfiles/shared/* | *.dotfiles/linux/* | *.dotfiles/windows/*) continue ;;
  esac
  if [[ ! -e $link || $target == *.dotfiles/* ]]; then
    echo "unlink stale $link -> $target"
    [[ ${#dry[@]} -gt 0 ]] || rm "$link"
  fi
done < <(find "$HOME" -maxdepth 12 \
  \( -path "$root" -o -path "$HOME/.cache" -o -path "$HOME/.npm" -o -path "$HOME/.cargo" -o -path "$HOME/.rustup" -o -path "$HOME/.local/share" -o -name node_modules \) -prune -o \
  -type l -lname '*.dotfiles/*' -print0 2>/dev/null)

for profile in "${profiles[@]}"; do
  [[ -d $root/$profile ]] || { echo "no such profile: $profile" >&2; exit 1; }
  pkgs=()
  for d in "$root/$profile"/*/; do
    name=$(basename "$d")
    [[ " ${SKIP:-} " == *" $name "* ]] || pkgs+=("$name")
  done
  echo "stow $profile: ${pkgs[*]}"
  stow "${dry[@]}" -R -d "$root/$profile" -t "$HOME" "${pkgs[@]}"
done
