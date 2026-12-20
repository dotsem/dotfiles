-- Keybinds mirroring linux/niri/.config/niri/config.kdl, with niri's Mod = Left Option.
-- Right Option stays free as AltGr for the Belgian PC layout. Sided chords need
-- Input Monitoring for OmniWM.
--
-- OmniWM matches physical keys by their US-QWERTY name, so each bind names the key
-- by position: niri's AZERTY "Mod+Q" is the key US calls "A", and so on.
local wm = omniwm
local cmd, act = wm.cmd, wm.act

local function bind(chord, action)
  wm.keymap.set("Left Option+" .. chord, action)
end

local function spotify(verb)
  return act.launch({ "/usr/bin/osascript", "-e", 'tell application "Spotify" to ' .. verb })
end

-- apps (niri spawn binds)
bind("Return", act.launch({ "/usr/bin/open", "-na", "Alacritty" }))
-- like niri's spawn: a new window every time. -n hands off to the running brave,
-- which opens the window itself; openApp would only focus an existing one
bind("G", act.launch({ "/usr/bin/open", "-na", "Brave Browser", "--args", "--new-window" }))
bind("Control+X", act.openApp("com.apple.finder"))
bind("Semicolon", act.launch({ "/usr/bin/open", "-na", "Alacritty", "--args", "-e", "/run/current-system/sw/bin/btop" })) -- AZERTY M
bind("I", act.launch({ "/usr/sbin/screencapture", "-i", "-c" }))
bind("Shift+I", act.launch({ "/usr/sbin/screencapture", "-i", "-c" }))
bind("L", act.launch({ "/usr/bin/pmset", "displaysleepnow" }))

-- noctalia panels -> omniwm's command palette
bind("X", cmd.openCommandPalette("applications"))
bind("V", cmd.openCommandPalette("clipboard"))
bind("Shift+H", cmd.openCommandPalette("commands"))
bind("M", cmd.openSettings()) -- AZERTY comma

-- media
bind("K", spotify("playpause"))
bind("Control+K", spotify("previous track"))
bind("Shift+K", spotify("next track"))

-- windows and columns (AZERTY Q/D = US A/D)
bind("T", cmd.toggleOverview())
bind("Escape", cmd.closeFocusedWindow())
bind("A", cmd.focus("left"))
bind("D", cmd.focus("right"))
bind("Shift+A", cmd.moveColumn("left"))
bind("Shift+D", cmd.moveColumn("right"))
-- niri's Mod+Alt can't exist when Mod is Option
bind("Home", cmd.focusColumn("first"))
bind("End", cmd.focusColumn("last"))
bind("Control+A", cmd.moveColumnToFirst())
bind("Control+D", cmd.moveColumnToLast())
bind("F", cmd.toggleContainerFullPrimarySpan())
bind("Control+F", cmd.toggleFullscreen())
bind("Shift+F", cmd.expandContainerToAvailablePrimarySpan())
bind("Shift+V", cmd.toggleFocusedWindowFloating())
bind("Z", cmd.consumeOrExpelWindowLeft()) -- AZERTY W
bind("Shift+Z", cmd.consumeOrExpelWindowRight())
bind("R", cmd.cycleSize("forward"))
bind("C", cmd.alignColumn("center"))

-- workspaces (AZERTY Z/S = US W/S)
bind("W", cmd.switchWorkspace("prev"))
bind("S", cmd.switchWorkspace("next"))
bind("Shift+W", cmd.moveColumnToWorkspace("up"))
bind("Shift+S", cmd.moveColumnToWorkspace("down"))
-- the number row by position: & é " ' ( § è ! ç
for n = 1, 9 do
  bind(tostring(n), cmd.switchWorkspace(n))
  bind("Control+" .. n, cmd.moveToWorkspace(n))
end

-- monitors (AZERTY A/E = US Q/E)
bind("Q", cmd.focusMonitor("prev"))
bind("E", cmd.focusMonitor("next"))
bind("Shift+Q", cmd.moveToMonitor("left"))
bind("Shift+E", cmd.moveToMonitor("right"))

-- OmniWM's default workspaces 6 and 7 carry emoji display names. Dispatches made while
-- this file loads are dropped, hence the timer.
local function plainWorkspaceNames()
  for n = 1, 9 do
    wm.dispatch("workspace", "rename", tostring(n), tostring(n))
  end
end
wm.timer({ afterSeconds = 1 }, plainWorkspaceNames)
wm.on("config.reloaded", plainWorkspaceNames)

local function workspaceRow(ctx, name)
  for _, row in ctx.workspaces or {} do
    if row.name == name or row.displayName == name then
      return row
    end
  end
  return nil
end

local function isEmpty(row)
  return row ~= nil and row.windowCounts ~= nil and row.windowCounts.total == 0
end

-- Closing a window can make macOS activate an app from the workspace you came from (its app
-- order is global, not per workspace), and OmniWM follows that app over there. Remember the
-- workspace the close happened on, and pull focus back when the jump follows within a second.
local returnTo = nil -- { name = workspace name, closedId = window id }
local returnExpiry = nil

local function rememberReturn(name, closedId)
  returnTo = { name = name, closedId = closedId }
  if returnExpiry then
    returnExpiry.cancel()
  end
  -- omniwm timers are 1s minimum
  returnExpiry = wm.timer({ afterSeconds = 1 }, function()
    returnTo = nil
  end)
end

wm.on("window.close", function(event)
  local row = event.workspaceName and workspaceRow(event, event.workspaceName)
  if row == nil then
    return
  end
  if row.current then
    rememberReturn(row.name, event.id)
  elseif isEmpty(row) then
    -- the jump beat the close event; only trusted for an emptied workspace, since a background
    -- window closing on a workspace that still has windows looks identical
    wm.dispatch("workspace", "focus-name", row.name)
  end
end, { reads = { "workspaces", "details" } })

-- focusRank 0 is the most recently focused window
local function recentWindowOn(ctx, row, excludeId)
  local best = nil
  for _, w in ctx.windows or {} do
    if (w.workspace == row.name or w.workspace == row.id) and w.id ~= excludeId
      and (best == nil or (w.focusRank or math.huge) < (best.focusRank or math.huge)) then
      best = w
    end
  end
  return best
end

-- macOS always keeps an app frontmost, so on an empty workspace the previous workspace's app
-- stays focused and receives keystrokes. Hand focus to Finder, unless a Finder window lives on
-- another workspace: activating Finder would then drag OmniWM over there.
local function finderHasWindows(ctx)
  for _, w in ctx.windows or {} do
    if w.bundleId == "com.apple.finder" then
      return true
    end
  end
  return false
end

-- Niri keeps exactly one empty workspace after the last occupied one. OmniWM's workspaces are
-- a fixed 1-9, so anything that lands past that n+1 (swipe, next, a number key) is sent back.
local function trailingEmptyNumber(ctx)
  local last = 0
  for _, row in ctx.workspaces or {} do
    if row.number and row.windowCounts and row.windowCounts.total > 0 then
      last = math.max(last, row.number)
    end
  end
  return last + 1
end

wm.on("workspace.active", function(event)
  if returnTo ~= nil and event.name ~= returnTo.name then
    local target = returnTo
    returnTo = nil
    wm.dispatch("workspace", "focus-name", target.name)
    local row = workspaceRow(event, target.name)
    local window = row and recentWindowOn(event, row, target.closedId)
    if window then
      wm.dispatch("window", "focus", window.id)
    end
    return
  end
  local row = workspaceRow(event, event.name)
  local cap = trailingEmptyNumber(event)
  if row and row.number and row.number > cap then
    wm.dispatch("workspace", "focus-name", tostring(cap))
    return
  end
  if isEmpty(workspaceRow(event, event.name)) and not finderHasWindows(event) then
    -- activate, not open: open would make Finder spawn a new window
    wm.launch({ "/usr/bin/osascript", "-e", 'tell application "Finder" to activate' })
  end
end, { reads = { "workspaces", "windows", "details" } })

-- niri's move-workspace-up/down (Mod+Ctrl+Z/S): OmniWM can't reorder workspaces, so swap the
-- windows of two neighbours in one batch, in column order, and follow them.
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

-- The batch refuses the focused window, so that one moves on its own afterwards.
-- shortcut: it lands in the last column. move-column-to-index dispatched from Lua is ignored in
-- v0.9.5 (the CLI works); restore its column once a newer OmniWM honours that dispatch.
local function swapWorkspaceWindows(ctx, from, to)
  local focusedId = ctx.focusTarget and ctx.focusTarget.id
  local rows, focused = {}, nil
  local function queue(source, dest)
    for _, w in windowsOn(ctx, source) do
      if w.id == focusedId then
        focused = { window = w, dest = dest }
      else
        table.insert(rows, { action = "move-to-workspace", id = w.id, workspaceId = dest.id, fromWorkspaceId = source.id })
        -- the move alone inserts next to the target's active column, scrambling the order
        local column = w.columnIndex or w.column
        if column then
          table.insert(rows, { action = "place-in-own-column", id = w.id, slot = column, fromWorkspaceId = source.id })
        end
      end
    end
  end
  queue(from, to)
  queue(to, from)
  if #rows > 0 then
    wm.dispatch("batch", rows)
  end
  if focused then
    wm.dispatch("window", "move-to-workspace", focused.window.id, focused.dest.name)
  end
  return focused and focused.window
end

local function moveWorkspace(step)
  return function(ctx)
    local current = nil
    for _, row in ctx.workspaces or {} do
      if row.current then
        current = row
      end
    end
    local target = current and current.number and current.number + step
    -- never past the trailing empty workspace, or a gap opens up
    if target == nil or target < 1 or target > trailingEmptyNumber(ctx) then
      return
    end
    local targetRow = workspaceRow(ctx, tostring(target))
    if targetRow then
      local focused = swapWorkspaceWindows(ctx, current, targetRow)
      wm.dispatch("workspace", "focus-name", targetRow.name)
      if focused then
        wm.dispatch("window", "focus", focused.id)
      end
    end
  end
end

local workspaceReads = { reads = { "workspaces", "windows", "details", "focusTarget" } }
wm.keymap.set("Left Option+Control+W", moveWorkspace(-1), workspaceReads)
wm.keymap.set("Left Option+Control+S", moveWorkspace(1), workspaceReads)
