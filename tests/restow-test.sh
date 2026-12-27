#!/usr/bin/env bash
# Runs restow.sh against a throwaway $HOME and checks what it links and deletes.
# usage: tests/restow-test.sh
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME=$tmp/home
repo=$HOME/.dotfiles
fails=0

check() { # check <description> <command...>
  if "${@:2}"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}

mkdir -p "$repo"/shared/{fish/.config/fish,zed/.config/zed,t3/.t3/userdata} \
  "$repo"/linux/niri/.config/niri "$repo"/macos/karabiner/.config/karabiner
cp "$here/restow.sh" "$repo/"
echo repo >"$repo/shared/fish/.config/fish/config.fish"
echo repo >"$repo/shared/zed/.config/zed/settings.json"
echo repo >"$repo/shared/t3/.t3/userdata/settings.json"
echo repo >"$repo/linux/niri/.config/niri/config.kdl"
echo repo >"$repo/macos/karabiner/.config/karabiner/karabiner.json"

# an older layout that folded ~/.t3 into the repo
ln -s .dotfiles/shared/t3/.t3 "$HOME/.t3"

# a real file blocking a link, and one belonging to a skipped package
mkdir -p "$HOME/.config/fish" "$HOME/.config/zed"
echo user >"$HOME/.config/fish/config.fish"
echo user >"$HOME/.config/zed/settings.json"

# stow's own dry run still sees the conflict -f would have removed, and exits non-zero
out=$(SKIP=zed bash "$repo/restow.sh" -n -f shared linux macos 2>&1 || true)
check "dry run deletes nothing" grep -qx user "$HOME/.config/fish/config.fish"
check "dry run reports the conflict" grep -q "remove conflicting $HOME/.config/fish/config.fish" <<<"$out"

SKIP=zed bash "$repo/restow.sh" -f shared linux macos >/dev/null
check "-f replaces a blocking file with a link" test -L "$HOME/.config/fish/config.fish"
check "-f leaves skipped packages alone" grep -qx user "$HOME/.config/zed/settings.json"
check "new directories are folded" test -L "$HOME/.config/niri"
check "unfolded packages get a real directory" bash -c '[[ -d $1 && ! -L $1 ]]' _ "$HOME/.t3"
check "unfolded packages link files, not directories" bash -c '[[ -L $1/userdata/settings.json && ! -L $1/userdata ]]' _ "$HOME/.t3"
check "repo files survive" grep -qx repo "$repo/linux/niri/.config/niri/config.kdl"
check "-f keeps repo files reached through a folded link" grep -qx repo "$repo/shared/t3/.t3/userdata/settings.json"

out=$(SKIP=zed bash "$repo/restow.sh" -f shared linux macos)
check "rerun removes nothing" bash -c '! grep -q "remove conflicting" <<<"$1"' _ "$out"
check "macos links are not treated as stale" bash -c '! grep -q "unlink stale" <<<"$1"' _ "$out"

rm -rf "$HOME/.config/niri" "$HOME/.config/karabiner"
SKIP=zed bash "$repo/restow.sh" >/dev/null 2>&1 || true
if [[ $(uname) == Darwin ]]; then
  check "no profile args stows macos on darwin" test -L "$HOME/.config/karabiner"
  check "no profile args skips linux on darwin" test ! -e "$HOME/.config/niri"
else
  check "no profile args stows linux on linux" test -L "$HOME/.config/niri"
  check "no profile args skips macos on linux" test ! -e "$HOME/.config/karabiner"
fi

check "unknown flag is rejected" bash -c '! bash "$1" -x 2>/dev/null' _ "$repo/restow.sh"

[[ $fails -eq 0 ]] || { echo "$fails failed"; exit 1; }
