-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

-- default's look with tighter bar buttons; omniwm hardcodes 8pt between widgets, so only the padding can shrink.
-- An override can't require the file it replaces, so the options are copied from default/lib/look.luau.
local base = require("./skin")({
    capsules = true,
    commandPalettePanel = function(_, props)
        props.radius = 28
        props.material = "glass"
        props.center = false
        return ui.column(props)
    end,
})

local look = table.clone(base)

function look.bar(ctx, props)
    props.pad = props.pad or look.scale(ctx)
    return base.bar(ctx, props)
end

return table.freeze(look)
