#!/usr/bin/env bash
# Commits and pushes in a throwaway repo using the shared git config, with whatever git and sed the host has.
# Going through real git also catches a git too old for hook.<name>.command, which it ignores silently.
# usage: tests/git-hooks-test.sh
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

check() { # check <description> <command...>
  if "${@:2}"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}

# the config refers to ~/.config/git/hooks, so give it a home that resolves to this checkout
export HOME=$tmp/home GIT_CONFIG_GLOBAL=$here/shared/git/.gitconfig GIT_CONFIG_NOSYSTEM=1
mkdir -p "$HOME/.config"
ln -s "$here/shared/git/.config/git" "$HOME/.config/git"
unset CODEX_THREAD_ID CODEX_SESSION_ID CODEX_SANDBOX

git init -q --bare "$tmp/remote"
git init -q "$tmp/repo"
cd "$tmp/repo"
git remote add origin "$tmp/remote"
printf '#!/bin/sh\ntouch .git/local-ran\n' >.git/hooks/pre-commit
printf '#!/bin/sh\ncp "$1" .git/local-msg\n' >.git/hooks/commit-msg
chmod +x .git/hooks/pre-commit .git/hooks/commit-msg

msg=$tmp/message
cat >"$msg" <<'EOF'
feat: thing

Co-Authored-By: Claude Opus <noreply@anthropic.com>
co-authored-by: Codex <noreply@openai.com>
Co-authored-by: Human <human@example.com>
🤖 Generated with [Claude Code](https://claude.com/claude-code)
EOF

git commit -q --allow-empty -F "$msg"
git log -1 --format=%B >"$msg"
check "strips anthropic co-author, any case" bash -c '! grep -qi "noreply@anthropic" "$1"' _ "$msg"
check "strips openai co-author" bash -c '! grep -qi "noreply@openai" "$1"' _ "$msg"
check "strips generated-with footer" bash -c '! grep -q "Generated with" "$1"' _ "$msg"
check "keeps human co-author" grep -q "human@example.com" "$msg"
check "keeps subject" grep -qx "feat: thing" "$msg"
check "leaves no backup file" bash -c '[ -z "$(ls .git | grep COMMIT_EDITMSG.)" ]'

check "runs the repo-local hook" test -e .git/local-ran
check "repo-local commit-msg sees the stripped message" bash -c '[ -s .git/local-msg ] && ! grep -qi "noreply@" .git/local-msg'
check "core.hooksPath stays unset, lefthook refuses to install otherwise" bash -c '! git config core.hooksPath >/dev/null'

check "pre-push blocks codex sessions" bash -c '! CODEX_THREAD_ID=1 git push -q origin HEAD:main 2>/dev/null'
check "blocked push leaves the remote empty" bash -c '[ -z "$(git ls-remote origin)" ]'
check "pre-push allows humans" git push -q origin HEAD:main

[[ $fails -eq 0 ]] || { echo "$fails failed"; exit 1; }
