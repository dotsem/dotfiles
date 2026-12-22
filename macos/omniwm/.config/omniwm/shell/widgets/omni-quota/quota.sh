#!/bin/bash
# prints one plan's usage windows as "label|used %|reset epoch|window seconds;...", or nothing
# when unavailable. usage: quota.sh claude|codex

# "Dec 23 at 1am" + timezone -> epoch, or nothing when unreadable
reset_epoch() {
  local text="$1" zone="$2" now="${NOW:-$(date +%s)}" year at
  [[ "$text" =~ :[0-9]{2}[ap]m$ ]] || text=$(sed -E 's/([ap]m)$/:00\1/' <<<"$text")
  year=$(date -r "$now" +%Y)
  at=$(TZ="$zone" date -j -f "%Y %b %d at %I:%M%p %S" "$year $text 00" +%s 2>/dev/null) || return 0
  # the text has no year: a date well in the past belongs to the next one
  if [ "$at" -lt $((now - 86400)) ]; then
    at=$(TZ="$zone" date -j -f "%Y %b %d at %I:%M%p %S" "$((year + 1)) $text 00" +%s)
  fi
  echo "$at"
}

# shortcut: scrapes the /usage text, since the CLI has no json for it. If anthropic rewords it
# the bar shows no claude quota; switch once a structured source exists
parse_claude() {
  local line label period used at out=""
  local usage='^Current (session|week \(([^)]*)\)): ([0-9]+)% used' reset='resets (.+) \(([^)]+)\)$'
  while IFS= read -r line; do
    [[ "$line" =~ $usage ]] || continue
    used="${BASH_REMATCH[3]}"
    case "${BASH_REMATCH[2]}" in
      "") label="Session" period=18000 ;;
      "all models") label="Weekly" period=604800 ;;
      *) label="Weekly · ${BASH_REMATCH[2]}" period=604800 ;;
    esac
    at=""
    [[ "$line" =~ $reset ]] && at=$(reset_epoch "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}")
    out+="${out:+;}$label|$used|$at|$period"
  done
  [ -n "$out" ] && echo "$out"
}

parse_codex() {
  /usr/bin/jq -r 'select(.id == 2 and .result.rateLimits) | .result.rateLimits
    | [.primary, .secondary | select(. != null)
        | (.windowDurationMins // null) as $mins
        | [(if $mins == 300 then "Session" elif $mins == 10080 then "Weekly"
            elif $mins then "\($mins / 60 | floor)h" else "Limit" end),
           .usedPercent, .resetsAt // "", (if $mins then $mins * 60 else "" end)]
        | map(tostring) | join("|")]
    | join(";")'
}

read_claude() {
  # a local command: no model call, no tokens
  claude -p "/usage" --output-format json --no-session-persistence </dev/null | /usr/bin/jq -r '.result // empty'
}

read_codex() {
  # the server quits when stdin closes, so hold it open until the answer is in
  {
    echo '{"id":1,"method":"initialize","params":{"clientInfo":{"name":"omni-quota","version":"1"}}}'
    echo '{"method":"initialized"}'
    echo '{"id":2,"method":"account/rateLimits/read"}'
    sleep 6
  } | codex app-server
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  # omniwm launches programs without the login shell's PATH
  export PATH="$PATH:/run/current-system/sw/bin:/opt/homebrew/bin"
  cd "$HOME" || exit
  case "$1" in
    claude) read_claude 2>/dev/null | parse_claude ;;
    codex) read_codex 2>/dev/null | parse_codex ;;
  esac
fi
