#!/bin/bash
# run: bash tests/quota.test.sh
source "$(dirname "$0")/../quota.sh"
fail=0
check() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1: expected '$2', got '$3'"; fail=1; }; }
claude() { NOW=${2:-1797971000} parse_claude <<<"$1"; } # default now: 2026-12-22 21:23 in Brussels

check "claude session and week" "Session|5|1797984000|18000;Weekly|6|1798441200|604800" "$(claude $'intro\n\nCurrent session: 5% used · resets Dec 23 at 1am (Europe/Brussels)\nCurrent week (all models): 6% used · resets Dec 28 at 8am (Europe/Brussels)\n  66%  Check which models')"
check "claude per-model week" "Weekly · Opus|40|1798441200|604800" "$(claude 'Current week (Opus): 40% used · resets Dec 28 at 8am (Europe/Brussels)')"
check "claude reset with minutes" "Session|5|1797985740|18000" "$(claude 'Current session: 5% used · resets Dec 23 at 1:29am (Europe/Brussels)')"
check "claude other timezone" "Session|5|1797987600|18000" "$(claude 'Current session: 5% used · resets Dec 23 at 1am (UTC)')"
check "claude reset in the new year" "Weekly|6|1799046000|604800" "$(claude 'Current week (all models): 6% used · resets Jan 4 at 8am (Europe/Brussels)')"
check "claude without reset" "Session|0||18000" "$(claude 'Current session: 0% used')"
check "claude unreadable reset keeps usage" "Session|5||18000" "$(claude 'Current session: 5% used · resets someday')"
check "claude unknown output" "" "$(claude 'Please run /login')"

codex='{"id":1,"result":{}}
{"method":"account/updated","params":{}}
{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":12,"resetsAt":1798070400,"windowDurationMins":300},"secondary":{"usedPercent":34,"resetsAt":null,"windowDurationMins":10080}}}}'
check "codex both windows" "Session|12|1798070400|18000;Weekly|34||604800" "$(parse_codex <<<"$codex")"
check "codex only a weekly window" "Weekly|12||604800" "$(parse_codex <<<'{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":12,"windowDurationMins":10080},"secondary":null}}}')"
check "codex unknown window length" "Limit|12||" "$(parse_codex <<<'{"id":2,"result":{"rateLimits":{"primary":{"usedPercent":12}}}}')"
check "codex logged out" "" "$(parse_codex <<<'{"id":2,"error":{"code":-32600,"message":"not logged in"}}')"
exit $fail
