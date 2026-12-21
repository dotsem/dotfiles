#!/usr/bin/env bash
# Runs the global git hook dispatcher inside a throwaway repo, with whatever sed the host has.
# usage: tests/git-hooks-test.sh
set -euo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
hooks=$here/shared/git/.config/git/hooks
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
fails=0

check() { # check <description> <command...>
  if "${@:2}"; then echo "ok   $1"; else echo "FAIL $1"; fails=$((fails + 1)); fi
}

git init -q "$tmp/repo"
cd "$tmp/repo"
msg=.git/COMMIT_EDITMSG
cat >"$msg" <<'EOF'
feat: thing

Co-Authored-By: Claude Opus <noreply@anthropic.com>
co-authored-by: Codex <noreply@openai.com>
Co-authored-by: Human <human@example.com>
🤖 Generated with [Claude Code](https://claude.com/claude-code)
EOF

"$hooks/commit-msg" "$msg"
check "strips anthropic co-author, any case" bash -c '! grep -qi "noreply@anthropic" "$1"' _ "$msg"
check "strips openai co-author" bash -c '! grep -qi "noreply@openai" "$1"' _ "$msg"
check "strips generated-with footer" bash -c '! grep -q "Generated with" "$1"' _ "$msg"
check "keeps human co-author" grep -q "human@example.com" "$msg"
check "keeps subject" grep -qx "feat: thing" "$msg"
check "leaves no backup file" bash -c '[ -z "$(ls .git | grep COMMIT_EDITMSG.)" ]'

check "pre-push blocks codex sessions" bash -c '! CODEX_THREAD_ID=1 "$1" origin url 2>/dev/null' _ "$hooks/pre-push"
check "pre-push allows humans" env -u CODEX_THREAD_ID -u CODEX_SESSION_ID -u CODEX_SANDBOX "$hooks/pre-push" origin url

printf '#!/bin/sh\ntouch .git/local-ran\n' >.git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
"$hooks/pre-commit"
check "chains to the repo-local hook" test -e .git/local-ran

[[ $fails -eq 0 ]] || { echo "$fails failed"; exit 1; }
