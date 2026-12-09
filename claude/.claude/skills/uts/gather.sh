#!/bin/sh
# prints facts for the uts skill. every section is skipped when its source is missing; never fails.

section() { printf '\n## %s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

if have git && git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  last=$(git log -1 --format=%ct 2>/dev/null)
  if [ -n "$last" ]; then
    section "Dormancy"
    echo "last commit $(git log -1 --format='%ad' --date=short), $(( ($(date +%s) - last) / 86400 )) days ago"
    section "Recent commits"
    git log -15 --format='%h %ad %s' --date=short 2>/dev/null
  fi
  section "In flight"
  git status -sb 2>/dev/null | head -20
  git stash list 2>/dev/null | head -5
  git for-each-ref --format='%(refname:short) %(upstream:track)' refs/heads 2>/dev/null | grep -E 'ahead|gone' | head -10
  section "Markers (TODO / shortcut:)"
  git grep -nE 'TODO|shortcut:' -- ':!*.lock' ':!*lock.json' ':!*.md' 2>/dev/null | cut -c1-160 | head -20
  if have gh && have timeout; then
    prs=$(timeout 5 gh pr list --limit 10 2>/dev/null)
    issues=$(timeout 5 gh issue list --limit 10 2>/dev/null)
    [ -n "$prs" ] && { section "Open PRs"; echo "$prs"; }
    [ -n "$issues" ] && { section "Open issues"; echo "$issues"; }
  fi
fi

if [ -d docs/specs ]; then
  section "Specs (file: status)"
  for f in docs/specs/*.md; do
    [ -f "$f" ] || continue
    echo "$(basename "$f"): $(sed -n 's/^status:[[:space:]]*//p;' "$f" | head -1)"
  done | tail -20
fi

mem="$HOME/.claude/projects/$(pwd | sed 's/[/.]/-/g')/memory/MEMORY.md"
if [ -f "$mem" ]; then
  section "Memory"
  head -30 "$mem"
fi
exit 0
