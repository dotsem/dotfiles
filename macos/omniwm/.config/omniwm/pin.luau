-- Pins a floating window to every workspace. OmniWM has no pin, but an open scratchpad follows
-- you around, so pinned windows share one slot that opens by itself.
local SLOT = 1

return function(wm)
  local pin = {}

  pin.reads = { reads = { "windows", "details", "frames" } }

  -- how each window was before its pin, by id: "tiled", "floated" (by you) or "floating" (by itself)
  local before = {}

  local function find(ctx, id)
    for _, w in ctx.windows or {} do
      if w.id == id then
        return w
      end
    end
    return nil
  end

  local function stateOf(window)
    if not window.floating then
      return "tiled"
    end
    return if window.manualOverride == "force-float" then "floated" else "floating"
  end

  local function release(window)
    -- shortcut: a config reload forgets the state and assumes "floated", which tiles a window that
    -- floats by itself. Persist it if that gets in the way
    local was = before[window.id] or "floated"
    before[window.id] = nil
    wm.dispatch("window", "assign-to-scratchpad", window.id, SLOT)
    if was == "tiled" then
      return
    end
    -- leaving a slot forces the window to tile. The first toggle only clears that, which is enough
    -- for a window that floats by itself; the second forces it to float
    wm.dispatch("window", "toggle-floating", window.id)
    if was == "floated" then
      wm.dispatch("window", "toggle-floating", window.id)
    end
    if window.frame then
      wm.dispatch("window", "set-floating-frame", window.id, window.frame)
    end
  end

  function pin.toggle(ctx)
    local window = find(ctx, ctx.windowId)
    -- OmniWM refuses native fullscreen windows
    if window == nil or window.fullscreen == "native" then
      return
    end
    if window.scratchpadSlot == SLOT then
      release(window)
      return
    end
    before[window.id] = stateOf(window)
    wm.dispatch("window", "assign-to-scratchpad", window.id, SLOT)
    -- joining a closed slot hides the window. A launch callback runs after the assign, with a fresh read
    wm.launch({ "/usr/bin/true" }, function(_, after)
      local pinned = find(after, window.id)
      if pinned and pinned.hiddenReason == "scratchpad" then
        wm.dispatch(wm.cmd.scratchpad("toggle", SLOT))
      end
    end, pin.reads)
  end

  pin.showOrHide = wm.cmd.scratchpad("toggle", SLOT)

  wm.on("window.close", function(event)
    before[event.id] = nil
  end)

  return pin
end
