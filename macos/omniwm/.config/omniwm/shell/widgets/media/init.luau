-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

-- default's media widget with album art and the artist in the bar
local look = require("../lib/look")
local media = require("../lib/media")

local function cover(ctx, size: number, playing: boolean)
    local opacity = if playing then 1 else 0.5
    local artwork = ctx.select("media", "artwork")
    if artwork then
        return ui.image{ image = artwork, w = size, h = size, radius = look.radius(size * 0.2), opacity = opacity }
    end
    return ui.icon{ app = ctx.select("media", "bundle"), w = size, h = size, placeholder = "music.note", opacity = opacity }
end

function render(ctx)
    local m = media.state(ctx)
    if not m then
        return ui.box{ w = 0, h = 0 }
    end
    local scale = look.scale(ctx)
    local props = { gap = 7 * scale, onClick = ui.popout, onRightClick = m.toggle, help = m.help,
        cover(ctx, 22 * scale, m.playing) }
    if not ctx.select("bar", "style", "vertical") then
        props[#props + 1] = look.text{ text = m.title, size = 13 * scale, weight = "medium", maxWidth = 180 * scale }
        if m.artist and m.artist ~= "" then
            -- keep last: a crowded bar drops a row's items from the end, so the artist goes first
            props[#props + 1] = look.text{ text = m.artist, size = 13 * scale, color = "secondaryForeground",
                maxWidth = 140 * scale }
        end
    end
    return look.bar(ctx, props)
end

function popout(ctx)
    local m = media.model(ctx)
    return look.panel(ctx, { w = look.width + 28, look.heading("Media"), media.content(ctx, false, nil, m) })
end
