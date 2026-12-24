-- macOS native fullscreen (green button, browser video) moves a window to its own Space and leaves
-- a black placeholder in the row. Keyboard focus only selects that placeholder, so these bring
-- the real window forward, like niri's inline fullscreen.
return function(wm)
  local native = {}
  local cmd = wm.cmd

  native.reads = { reads = { "workspaceWindows", "workspaces", "focusTarget", "columns", "details" } }

  -- the checks drop the focus when you've already moved on before it runs
  function native.land(workspaceId, target)
    if workspaceId == nil or target == nil or not target.nativeFullscreen then
      return false
    end
    wm.dispatch("window", "focus", target.id, { targetOf = workspaceId, nativeFullscreen = true })
    return true
  end

  local function workspaceId(ctx)
    for _, row in ctx.workspaces or {} do
      if row.name == ctx.workspace then
        return row.id
      end
    end
    return nil
  end

  local function hasNative(ctx)
    for _, w in ctx.workspaceWindows or {} do
      if w.fullscreen == "native" then
        return true
      end
    end
    return false
  end

  -- nil unless the focused window is native fullscreen
  local function focusedNative(ctx)
    local id = ctx.windowId or (ctx.focusTarget and ctx.focusTarget.id)
    for _, w in ctx.workspaceWindows or {} do
      if w.id == id and w.fullscreen == "native" then
        return w
      end
    end
    return nil
  end

  -- focusRank 0 is the most recently focused window
  local function recentInColumn(ctx, column)
    local best = nil
    for _, w in ctx.workspaceWindows or {} do
      if w.column == column and not w.minimized
        and (best == nil or (w.focusRank or math.huge) < (best.focusRank or math.huge)) then
        best = w
      end
    end
    return best
  end

  function native.focus(direction)
    local step = if direction == "left" then -1 else 1
    return function(ctx)
      -- cmd.focus never raises the window, so macOS would stay in the fullscreen Space;
      -- a window focus does raise it
      local leaving = focusedNative(ctx)
      local neighbour = leaving and leaving.column and recentInColumn(ctx, leaving.column + step)
      if neighbour then
        wm.dispatch("window", "focus", neighbour.id)
        return
      end
      wm.dispatch(cmd.focus(direction))
      if not hasNative(ctx) then
        return
      end
      local before = ctx.focusTarget and ctx.focusTarget.id
      -- a launch callback runs after the pending dispatch, with a fresh read
      wm.launch({ "/usr/bin/true" }, function(_, after)
        local target = after.focusTarget
        -- focusTarget lags until macOS confirms a normal window, so an unchanged one is the
        -- fullscreen window being left: focusing it would bounce back
        if target and target.id ~= before then
          native.land(workspaceId(after), target)
        end
      end, native.reads)
    end
  end

  local closing = nil -- { id = window id, expiry = timer }

  -- closing goes through the title bar's close button, which native fullscreen hides, so leave
  -- fullscreen first and close on the event below
  function native.close(ctx)
    local window = focusedNative(ctx)
    if window == nil then
      wm.dispatch(cmd.closeFocusedWindow())
      return
    end
    local id = window.id
    if closing then
      if closing.id == id then
        return -- toggling again mid-exit could re-enter fullscreen
      end
      closing.expiry.cancel()
    end
    -- without an expiry, a failed exit would close the window whenever you leave fullscreen later
    closing = { id = id, expiry = wm.timer({ afterSeconds = 5 }, function()
      closing = nil
    end) }
    wm.dispatch(cmd.toggleNativeFullscreen())
  end

  wm.on("window.fullscreen", function(event)
    if closing and event.id == closing.id and not event.fullscreen then
      closing.expiry.cancel()
      closing = nil
      wm.dispatch("window", "close", event.id)
    end
  end)

  return native
end
