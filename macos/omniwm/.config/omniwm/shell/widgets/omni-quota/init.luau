-- claude and codex plan usage: a ring per provider in the bar, every window in the popout
local look = require("../lib/look")
local stats = require("../lib/stats")
local card = require("@self/card")
local providers = require("@self/providers")
local usage = require("@self/usage")

local WIDTH = 344

function render(ctx: Context)
    local scale = look.scale(ctx)
    local props = { gap = 6 * scale, onClick = ui.popout, help = "AI plan usage" }
    for _, provider in providers do
        local window = usage.parse(ctx.data.vars["quota_" .. provider.id])[1]
        if window then
            local severity = usage.severity(window, ctx.data.seconds)
            local ring = 22 * scale
            props[#props + 1] = stats.gauge(window.used, ring, card.colors[severity], provider.logo(ring * 0.5))
            props[#props + 1] = look.text{ text = window.used .. "%", size = 13 * scale, weight = "medium",
                color = if severity == "ok" then "foreground" else card.colors[severity] }
        end
    end
    if #props == 0 then
        props[1] = look.barGlyph(ctx, { name = "gauge.with.dots.needle.33percent" })
    end
    return look.bar(ctx, props)
end

local function updatedText(ctx: Context): string
    local updated = tonumber(ctx.data.vars.quota_updated)
    if not updated then
        return "Not updated yet"
    end
    local age = ctx.data.seconds - updated
    return if age < 60 then "Updated just now" else "Updated " .. usage.duration(age) .. " ago"
end

function popout(ctx: Context)
    local panel = { gap = 12,
        ui.row{ w = WIDTH,
            ui.column{ gap = 2, center = false,
                look.text{ text = "Omni Quota", size = 16, weight = "semibold" },
                look.text{ text = updatedText(ctx), size = 11, color = "secondaryForeground" } },
            ui.box{ grow = 1, h = 1 },
            look.button("arrow.clockwise", function() omniwm.invokeFlexCommand("Refresh AI quota") end,
                { help = "Refresh" }) } }
    for _, provider in providers do
        panel[#panel + 1] = card.render(ctx, provider, usage.parse(ctx.data.vars["quota_" .. provider.id]), WIDTH)
    end
    return look.panel(ctx, panel)
end
