-- one provider's card in the panel; layout after Headroom
local look = require("../../lib/look")
local usage = require("./usage")

local PAD = 12
local COLORS = { ok = "success", warn = "warning", critical = "error" }

local card = { colors = COLORS }

local function spread(width: number, left, right)
    return ui.row{ w = width, left, ui.box{ grow = 1, h = 1 }, right }
end

local function caption(text: string, color: Color?)
    return look.text{ text = text, size = 11, color = color or "secondaryForeground" }
end

local function meter(width: number, height: number, share: number, color: Color)
    local filled = math.clamp(share, 0, 1) * width
    return ui.stack{ w = width, h = height,
        ui.box{ w = width, h = height, radius = height / 2, fill = "foreground/0.1" },
        filled > 0 and ui.box{ align = "leading", w = math.max(height, filled), h = height, radius = height / 2,
            fill = color, animate = "ease" } or nil }
end

local function resetText(ctx: Context, window, now: number): string
    if not window.resetsAt then
        return "No reset time"
    end
    if window.resetsAt <= now then
        return "Reset, waiting for new numbers"
    end
    local left = window.resetsAt - now
    local clock = ctx.format.date(window.resetsAt, if left < 86400 then "jmm" else "EEEjmm") or ""
    return "Resets in " .. usage.duration(left) .. " · " .. clock
end

local function windowRows(ctx: Context, window, width: number)
    local now = ctx.data.seconds
    local severity = usage.severity(window, now)
    local forecast = usage.forecast(window, now)
    local rows = { gap = 5, center = false,
        spread(width, look.text{ text = window.label, size = 13 },
            look.text{ text = window.used .. "% used", size = 13, weight = "semibold",
                color = if severity == "ok" then "foreground" else COLORS[severity] }),
        meter(width, 8, window.used / 100, COLORS[severity]) }
    if forecast then
        -- time passed, on the same scale: usage ahead of this line is too fast
        rows[#rows + 1] = meter(width, 3, forecast.elapsed, "foreground/0.45")
    end
    rows[#rows + 1] = spread(width, caption(resetText(ctx, window, now)),
        forecast and forecast.text and caption(forecast.text,
            if forecast.severity == "ok" then nil else COLORS[forecast.severity]) or nil)
    return ui.column(rows)
end

function card.render(ctx: Context, provider, windows, width: number)
    local inner = width - PAD * 2
    local title = ui.row{ gap = 10, provider.logo(20),
        look.text{ text = provider.name, size = 14, weight = "semibold" } }
    local group = { w = width, pad = PAD, gap = 14,
        spread(inner, title, look.button("arrow.up.right.square", function() omniwm.open(provider.page) end,
            { help = "Open the usage page" })) }
    for _, window in windows do
        group[#group + 1] = windowRows(ctx, window, inner)
    end
    if #windows == 0 then
        group[#group + 1] = caption("No numbers. Signed in? Run: " .. provider.login)
    end
    return look.group(group)
end

return card
