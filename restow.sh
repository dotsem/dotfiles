#!/usr/bin/env bash
# Restow dotfiles packages into $HOME.
# usage: [SKIP="bash ..."] ./restow.sh [-n] [-f] [profile...]   (default profiles: shared + linux or macos)
#   -n  dry run
#   -f  delete files that block a link first (unattended first boot); never touches repo files
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
# Packages whose target dir must stay a real directory with only the tracked files linked in.
# Folded, the app writes its databases and secrets into this repo, and t3 disables
# "No project" threads when its data dir sits inside a git repo.
nofold=(t3)
dry=()
force=0
while [[ ${1:-} == -* ]]; do
  case $1 in
    -n) dry=(-n) ;;
    -f) force=1 ;;
    *) echo "unknown flag: $1" >&2; exit 1 ;;
  esac
  shift
done
profiles=("$@")
if [[ ${#profiles[@]} -eq 0 ]]; then
  if [[ $(uname) == Darwin ]]; then profiles=(shared macos); else profiles=(shared linux); fi
fi

# links left behind by older layouts (broken, or pointing at a top-level package dir)
while IFS= read -r -d '' link; do
  target=$(readlink "$link")
  case $target in
    *.dotfiles/shared/* | *.dotfiles/linux/* | *.dotfiles/windows/* | *.dotfiles/macos/*) continue ;;
  esac
  if [[ ! -e $link || $target == *.dotfiles/* ]]; then
    echo "unlink stale $link -> $target"
    [[ ${#dry[@]} -gt 0 ]] || rm "$link"
  fi
done < <(find "$HOME" -maxdepth 12 \
  \( -path "$root" -o -path "$HOME/.cache" -o -path "$HOME/.npm" -o -path "$HOME/.cargo" -o -path "$HOME/.rustup" -o -path "$HOME/.local/share" -o -path "$HOME/Library" -o -name node_modules \) -prune -o \
  -type l -lname '*.dotfiles/*' -print0 2>/dev/null)

for profile in "${profiles[@]}"; do
  [[ -d $root/$profile ]] || { echo "no such profile: $profile" >&2; exit 1; }
  pkgs=()
  for d in "$root/$profile"/*/; do
    name=$(basename "$d")
    [[ " ${SKIP:-} " == *" $name "* ]] || pkgs+=("$name")
  done
  if [[ $force -eq 1 ]]; then
    for pkg in "${pkgs[@]}"; do
      while IFS= read -r -d '' src; do
        target="$HOME/${src#"$root/$profile/$pkg/"}"
        [[ -e $target || -L $target ]] || continue
        # already ours: a stow link, or reached through a folded directory link
        [[ -L $target && $(readlink "$target") == *.dotfiles/* ]] && continue
        parent=$(cd "$(dirname "$target")" 2>/dev/null && pwd -P || true)
        [[ $parent == "$root"* ]] && continue
        echo "remove conflicting $target"
        [[ ${#dry[@]} -gt 0 ]] || rm -rf "$target"
      done < <(find "$root/$profile/$pkg" ! -type d -print0)
    done
  fi

  folded=() unfolded=()
  for pkg in "${pkgs[@]}"; do
    if [[ " ${nofold[*]} " == *" $pkg "* ]]; then unfolded+=("$pkg"); else folded+=("$pkg"); fi
  done
  echo "stow $profile: ${pkgs[*]}"
  [[ ${#folded[@]} -eq 0 ]] || stow "${dry[@]}" -R -d "$root/$profile" -t "$HOME" "${folded[@]}"
  [[ ${#unfolded[@]} -eq 0 ]] || stow "${dry[@]}" -R --no-folding -d "$root/$profile" -t "$HOME" "${unfolded[@]}"
done
