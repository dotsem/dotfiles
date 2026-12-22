-- run: nix run nixpkgs#luau -- tests/usage.test.luau
local usage = require("../usage")

local function check(name, expected, actual)
    assert(expected == actual, `{name}: expected {expected}, got {actual}`)
    print("ok   " .. name)
end

local HOUR = 3600
local function window(used, remaining)
    return { label = "Session", used = used, resetsAt = remaining, period = 5 * HOUR }
end

local windows = usage.parse("Session|5|1797984000|18000;Weekly|34||604800")
check("parse count", 2, #windows)
check("parse label", "Session", windows[1].label)
check("parse used", 5, windows[1].used)
check("parse reset", 1797984000, windows[1].resetsAt)
check("parse missing reset", nil, windows[2].resetsAt)
check("parse unset", 0, #usage.parse(nil))

check("early window has no forecast", nil, usage.forecast(window(10, 4.9 * HOUR), 0).text)
check("steady use is projected", "≈ 50% by reset", usage.forecast(window(25, 2.5 * HOUR), 0).text)
check("fast use runs out", "Runs out in 37m", usage.forecast(window(80, 2.5 * HOUR), 0).text)
check("long lockout warns", "warn", usage.forecast(window(80, 2.5 * HOUR), 0).severity)
check("short lockout does not warn", "ok", usage.forecast(window(96, 0.25 * HOUR), 0).severity)
check("limit reached", "Limit reached", usage.forecast(window(100, HOUR), 0).text)
check("elapsed share", 0.5, usage.forecast(window(25, 2.5 * HOUR), 0).elapsed)
check("reset already passed", nil, usage.forecast(window(25, -5), 0))
check("no reset time", nil, usage.forecast({ label = "x", used = 5, period = 5 }, 0))

check("severity ok", "ok", usage.severity(window(50, 2.5 * HOUR), 9000))
check("severity from usage", "warn", usage.severity(window(80, 60), 0))
check("severity critical", "critical", usage.severity(window(95, 60), 0))
check("severity from forecast", "warn", usage.severity(window(60, 4 * HOUR), 0))

check("under a minute", "<1m", usage.duration(30))
check("minutes", "45m", usage.duration(45 * 60))
check("hours and minutes", "3h 12m", usage.duration(3 * HOUR + 12 * 60))
check("whole hours", "3h", usage.duration(3 * HOUR))
check("days and hours", "2d 4h", usage.duration(52 * HOUR))
