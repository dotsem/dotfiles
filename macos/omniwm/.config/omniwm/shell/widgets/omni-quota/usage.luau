-- parsing and forecasts, free of ui so tests/usage.test.luau can run it.
-- forecast rules from Headroom (LICENSE-headroom)

export type Window = { label: string, used: number, resetsAt: number?, period: number? }
export type Severity = "ok" | "warn" | "critical"
export type Forecast = { elapsed: number, severity: Severity, text: string? }

local WARN, CRITICAL = 75, 90
-- usage comes in bursts, so one busy morning would predict a whole week wrong
local MIN_ELAPSED = 0.15
-- running out only matters when it locks you out for this share of the window
local LOCKOUT_WARN = 0.1

local usage = {}

function usage.parse(value: string?): { Window }
    local windows = {}
    for _, entry in string.split(value or "", ";") do
        local label, used, resetsAt, period = table.unpack(string.split(entry, "|"))
        local percent = tonumber(used)
        if percent then
            windows[#windows + 1] = { label = label, used = percent, resetsAt = tonumber(resetsAt),
                period = tonumber(period) }
        end
    end
    return windows
end

function usage.duration(seconds: number): string
    local minutes = math.floor(seconds / 60)
    if minutes < 1 then
        return "<1m"
    end
    local hours, days = minutes // 60, minutes // 1440
    if days > 0 then
        return days .. "d" .. (if hours % 24 > 0 then ` {hours % 24}h` else "")
    end
    if hours > 0 then
        return hours .. "h" .. (if minutes % 60 > 0 then ` {minutes % 60}m` else "")
    end
    return minutes .. "m"
end

function usage.forecast(window: Window, now: number): Forecast?
    local period, resetsAt = window.period, window.resetsAt
    if not period or not resetsAt or resetsAt <= now then
        return nil
    end
    local remaining = math.min(resetsAt - now, period)
    local elapsed = period - remaining
    local share = elapsed / period
    if window.used >= 100 then
        return { elapsed = share, severity = "critical", text = "Limit reached" }
    end
    if share < MIN_ELAPSED then
        return { elapsed = share, severity = "ok" }
    end
    local rate = window.used / elapsed
    local projected = window.used + rate * remaining
    if projected < 100 then
        return { elapsed = share, severity = "ok", text = string.format("≈ %d%% by reset", projected) }
    end
    local runsOutIn = (100 - window.used) / rate
    return { elapsed = share, severity = if remaining - runsOutIn >= period * LOCKOUT_WARN then "warn" else "ok",
        text = "Runs out in " .. usage.duration(runsOutIn) }
end

function usage.severity(window: Window, now: number): Severity
    if window.used >= CRITICAL then
        return "critical"
    end
    local forecast = usage.forecast(window, now)
    return if window.used >= WARN or (forecast and forecast.severity == "warn") then "warn" else "ok"
end

return usage
