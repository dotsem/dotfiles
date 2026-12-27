local slots = require("./workspace-slots")

return function(wm, bindCorner)
  -- niri's move-workspace-up/down (Mod+Ctrl+Z/S): OmniWM can't reorder workspaces, so swap the
  -- windows of two of them in one batch, in column order, and follow them.
  local function byColumn(a, b)
    return (a.columnIndex or a.column or 0) < (b.columnIndex or b.column or 0)
  end

  local function windowsOn(ctx, row)
    local list = {}
    for _, w in ctx.windows or {} do
      if w.workspace == row.name or w.workspace == row.id then
        table.insert(list, w)
      end
    end
    table.sort(list, byColumn)
    return list
  end

  -- A batch may reposition the focused window within its workspace, only not move it to another,
  -- so it gets its column back once its move has landed. A launch callback runs after the
  -- pending dispatches, with a fresh read. Same slot numbering as the other windows' rows.
  local function restoreColumn(id, row, slot)
    wm.launch({ "/usr/bin/true" }, function(_, ctx)
      for _, w in ctx.windows or {} do
        if w.id == id then
          if w.workspace ~= row.name and w.workspace ~= row.id then
            wm.notify("workspace swap: focused window not on " .. row.name .. " yet")
            return
          end
          local ok, err = pcall(wm.dispatch, "batch", { { action = "place-in-own-column", id = id, slot = slot } })
          if not ok then
            wm.notify("workspace swap: " .. tostring(err))
          end
          return
        end
      end
    end, { reads = { "windows", "columns" } })
  end

  -- The batch refuses the focused window and fullscreen ones, so those move on their own
  -- afterwards; moveWorkspace moves the focused one. Native fullscreen windows sit in their own
  -- macOS space and stay where they are.
  local function swapWorkspaceWindows(ctx, from, to)
    local focusedId = ctx.focusTarget and ctx.focusTarget.id
    local rows, singles, focused = {}, {}, nil
    local function queue(source, dest)
      for _, w in windowsOn(ctx, source) do
        local column = w.columnIndex or w.column
        if w.fullscreen == "native" then
          continue
        elseif w.id == focusedId then
          focused = { window = w }
        elseif w.fullscreen then
          table.insert(singles, { window = w, dest = dest, column = column })
        else
          -- each move appends a column and windowsOn is in column order, so order holds; a
          -- place-in-own-column row would list the window twice, which a batch refuses
          table.insert(rows, { action = "move-to-workspace", id = w.id, workspaceId = dest.id, fromWorkspaceId = source.id })
        end
      end
    end
    queue(from, to)
    queue(to, from)
    if #rows > 0 then
      wm.dispatch("batch", rows)
    end
    for _, single in singles do
      wm.dispatch("window", "move-to-workspace", single.window.id, single.dest.name)
      if single.column then
        wm.dispatch("window", "place-in-own-column", single.window.id, single.column)
      end
    end
    return focused and focused.window
  end

  -- window rows only carry `column` with the "columns" read
  local workspaceReads = { reads = { "workspaces", "windows", "details", "focusTarget", "columns", "monitors" } }

  local function neighbour(step)
    return function(ctx, current)
      return slots.neighbour(ctx.workspaces, current, step)
    end
  end

  local function slot(n)
    return function(ctx, current)
      return slots.nth(ctx.workspaces, current, n)
    end
  end

  -- Lands on the other monitor's first empty workspace, so the swap is a plain move. OmniWM's
  -- own commands don't fit: swapping refuses workspaces assigned to a monitor, and a forced
  -- move-to-monitor takes the workspace itself along, which shifts the slots on both monitors.
  local function otherMonitor(step)
    return function(ctx, current)
      local monitor = slots.otherMonitor(ctx.monitors, step)
      if monitor == nil or current.windowCounts == nil or current.windowCounts.total == 0 then
        return nil
      end
      local target = slots.firstEmpty(ctx.workspaces, monitor.id)
      if target == nil then
        wm.notify("no empty workspace left on " .. monitor.name)
      end
      return target
    end
  end

  local function currentRow(ctx)
    for _, row in ctx.workspaces or {} do
      if row.current then
        return row
      end
    end
    return nil
  end

  local function moveWindowByWindow(ctx, current, targetRow, retry)
    local ok, focused = pcall(swapWorkspaceWindows, ctx, current, targetRow)
    if not ok then
      -- The batch refuses while a slide, swipe or resize is still settling on either
      -- workspace. It is the first dispatch, so a refused batch leaves nothing queued and
      -- one later attempt is safe; any other failure is rethrown, which drops the queue.
      local message = tostring(focused)
      if retry and string.find(message, "batch row", 1, true)
        and string.find(message, "gesture", 1, true) then
        wm.timer({ afterSeconds = 1 }, retry, workspaceReads)
        return
      end
      error(focused, 0)
    end
    wm.dispatch("workspace", "focus-name", targetRow.name)
    if focused then
      wm.dispatch("window", "move-to-workspace", focused.id, targetRow.name)
      wm.dispatch("window", "focus", focused.id)
      local column = focused.columnIndex or focused.column
      if column then
        restoreColumn(focused.id, targetRow, column)
      else
        wm.notify("workspace swap: focused window has no column")
      end
    end
  end

  -- Keeps stacks and tabs, which moving window by window flattens. It goes through the cli since
  -- wm.dispatch has no move-windows. A refusal (native fullscreen, a drag, omniwm before 0.9.7)
  -- moves nothing, so the other way can still take over.
  local function moveWhole(current, targetRow, retry)
    local argv = { "/opt/homebrew/bin/omniwmctl", "workspace", "move-windows", current.name, targetRow.name }
    wm.launch(argv, function(result, ctx)
      if result.status == "exited" and result.code == 0 then
        wm.dispatch("workspace", "focus-name", targetRow.name)
        return
      end
      local now = currentRow(ctx)
      if now and now.name == current.name then
        moveWindowByWindow(ctx, current, targetRow, retry)
      end
    end, workspaceReads)
  end

  local function total(row)
    return row.windowCounts and row.windowCounts.total
  end

  local function moveWorkspace(pickTarget, retried)
    return function(ctx)
      local current = currentRow(ctx)
      local targetRow = current and pickTarget(ctx, current)
      if targetRow == nil then
        return
      end
      local retry = if retried then nil else moveWorkspace(pickTarget, true)
      -- move-windows merges into an occupied workspace instead of swapping
      if total(targetRow) == 0 and total(current) ~= 0 then
        moveWhole(current, targetRow, retry)
      else
        moveWindowByWindow(ctx, current, targetRow, retry)
      end
    end
  end

  bindCorner("W", moveWorkspace(neighbour(-1)), workspaceReads)
  bindCorner("S", moveWorkspace(neighbour(1)), workspaceReads)
  for n = 1, 10 do
    bindCorner(tostring(n % 10), moveWorkspace(slot(n)), workspaceReads)
  end
  -- AZERTY A/E, the monitor keys from init.luau
  bindCorner("Q", moveWorkspace(otherMonitor(-1)), workspaceReads)
  bindCorner("E", moveWorkspace(otherMonitor(1)), workspaceReads)
end
