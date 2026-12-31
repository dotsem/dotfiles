-- Keybinds mirroring linux/niri/.config/niri/config.kdl, with niri's Mod = Left Option.
-- Right Option stays free as AltGr for the Belgian PC layout. Sided chords need
-- Input Monitoring for OmniWM.
--
-- OmniWM matches physical keys by their US-QWERTY name, so each bind names the key
-- by position: niri's AZERTY "Mod+Q" is the key US calls "A", and so on.
local wm = omniwm
local cmd, act = wm.cmd, wm.act
local slots = require("./workspace-slots")
local native = require("./native-fullscreen")(wm)
local pin = require("./pin")(wm)
-- these stay running for notifications, music, autofill, vpn or file sync. Alacritty because
-- quitting it takes the spare terminal along; its own windows already end with their process
local quitLast = require("./quit-last")(wm, {
  "com.bitwarden.desktop", "com.spotify.client", "net.whatsapp.WhatsApp",
  "com.microsoft.teams2", "com.microsoft.Outlook", "com.hnc.Discord",
  "io.tailscale.ipn.macsys", "com.google.drivefs", "org.alacritty",
})

local function bind(chord, action, opts)
  wm.keymap.set("Left Option+" .. chord, action, opts)
end

-- niri's Mod+Ctrl is the corner key, which karabiner sends as Cmd in apps but Ctrl in
-- terminals, so corner binds go on both. side effect: Option+thumb fires them too
local function bindCorner(key, action, opts)
  bind("Command+" .. key, action, opts)
  bind("Control+" .. key, action, opts)
end

local function spotify(verb)
  return act.launch({ "/usr/bin/osascript", "-e", 'tell application "Spotify" to ' .. verb })
end

-- apps (niri spawn binds)
local SPARE_TERMINAL = 'exec "$HOME/.config/omniwm/spare-terminal/terminal.sh"'
bind("Return", act.launch({ "/bin/bash", "-c", SPARE_TERMINAL .. " open" }))
wm.on("window.close", function()
  wm.launch({ "/bin/bash", "-c", SPARE_TERMINAL .. " reap" })
end, { filter = { bundleId = "org.alacritty" } })
-- like niri's spawn: a new window every time, on this workspace. openApp would only focus an existing one
local FUZZY_LAUNCHER = 'exec "$HOME/.config/omniwm/fuzzy-launcher/launcher.sh"'
bind("G", act.launch({ "/bin/bash", "-c", FUZZY_LAUNCHER .. ' open "/Applications/Brave Browser.app" new' }))
bindCorner("X", act.openApp("com.apple.finder"))
bind("Semicolon", act.launch({ "/usr/bin/open", "-na", "Alacritty", "--args", "-e", "/run/current-system/sw/bin/btop" })) -- AZERTY M
bind("I", act.launch({ "/usr/sbin/screencapture", "-i", "-c" }))
bind("Shift+I", act.launch({ "/usr/sbin/screencapture", "-i", "-c" }))
-- macos's own lock shortcut: displaysleepnow only locks after the screenLock delay.
-- keystroke picks the key by character, so "q" is right on AZERTY too
bind("L", act.launch({ "/usr/bin/osascript", "-e",
  'tell application "System Events" to keystroke "q" using {control down, command down}' }))

bind("X", act.launch({ "/bin/bash", "-c", FUZZY_LAUNCHER }))
-- ready before the first keypress, and a no-op when they already run, like after a config reload
wm.timer({ afterSeconds = 1 }, function()
  wm.launch({ "/bin/bash", "-c", FUZZY_LAUNCHER .. " start" })
  wm.launch({ "/bin/bash", "-c", SPARE_TERMINAL .. " start" })
end)

-- noctalia panels -> omniwm's command palette
bind("Shift+X", cmd.openCommandPalette("applications")) -- jumps to a running app
bind("V", cmd.openCommandPalette("clipboard"))
bind("Shift+H", cmd.openCommandPalette("commands"))
bind("M", cmd.openSettings()) -- AZERTY comma

-- media
bind("K", spotify("playpause"))
bindCorner("K", spotify("previous track"))
bind("Shift+K", spotify("next track"))

-- windows and columns (AZERTY Q/D = US A/D)
bind("T", cmd.toggleOverview())
bind("Escape", function(ctx)
  if not quitLast(ctx) then
    native.close(ctx)
  end
end, { reads = { "windows", table.unpack(native.reads.reads) } })
bind("A", native.focus("left"), native.reads)
bind("D", native.focus("right"), native.reads)
bind("Shift+A", cmd.moveColumn("left"))
bind("Shift+D", cmd.moveColumn("right"))
-- niri's Mod+Alt can't exist when Mod is Option
bind("Home", cmd.focusColumn("first"))
bind("End", cmd.focusColumn("last"))
bindCorner("A", cmd.moveColumnToFirst())
bindCorner("D", cmd.moveColumnToLast())
bind("F", cmd.toggleContainerFullPrimarySpan())
bindCorner("F", cmd.toggleFullscreen())
bind("Shift+F", cmd.expandContainerToAvailablePrimarySpan())
bind("Shift+V", cmd.toggleFocusedWindowFloating())
bind("P", pin.toggle, pin.reads)
bind("Shift+P", pin.showOrHide) -- all pinned windows at once
bind("Z", cmd.consumeOrExpelWindowLeft()) -- AZERTY W
bind("Shift+Z", cmd.consumeOrExpelWindowRight())
bind("R", cmd.cycleSize("forward"))
bind("C", cmd.alignColumn("center"))

-- workspaces (AZERTY Z/S = US W/S)
bind("W", cmd.switchWorkspace("prev"))
bind("S", cmd.switchWorkspace("next"))
-- floating windows (google drive) have no column, so those move as a single window
local function moveToNeighbourWorkspace(columnAction, windowAction)
  return function(ctx)
    for _, w in ctx.windows or {} do
      if w.id == ctx.windowId and w.floating then
        wm.dispatch(windowAction)
        return
      end
    end
    wm.dispatch(columnAction)
  end
end
bind("Shift+W", moveToNeighbourWorkspace(cmd.moveColumnToWorkspace("up"), cmd.moveToWorkspace("up")), { reads = { "windows" } })
bind("Shift+S", moveToNeighbourWorkspace(cmd.moveColumnToWorkspace("down"), cmd.moveToWorkspace("down")), { reads = { "windows" } })
-- the number row by position: & é " ' ( § è ! ç à. A slot is the nth workspace of the current monitor.
-- Like W/S: Shift takes the window along, the corner key the whole workspace (workspace-swap.luau)
for n = 1, 10 do
  local key = tostring(n % 10)
  bind(key, cmd.switchWorkspace("slot", n))
  bind("Shift+" .. key, cmd.moveToWorkspace("slot", n))
end

-- monitors (AZERTY A/E = US Q/E)
local function isEmpty(row)
  return row ~= nil and row.windowCounts ~= nil and row.windowCounts.total == 0
end

-- OmniWM only takes the cursor along to a window. On an empty monitor it would stay behind, and
-- focus-follows-mouse pulls focus back at the next mouse move.
local function focusMonitor(step)
  local action = cmd.focusMonitor(if step < 0 then "prev" else "next")
  return function(ctx)
    -- the command itself wraps around, so it only runs when there is a monitor on that side
    local monitor = slots.otherMonitor(ctx.monitors, step)
    if monitor == nil then
      return
    end
    wm.dispatch(action)
    local centre = slots.cursorCentre(ctx.monitors, monitor)
    if centre == nil then
      return
    end
    for _, row in ctx.workspaces or {} do
      if row.monitor == monitor.id and row.visible and isEmpty(row) then
        wm.launch(slots.warpCursor(centre))
        return
      end
    end
  end
end
local monitorReads = { reads = { "monitors", "workspaces", "details", "frames" } }
bind("Q", focusMonitor(-1), monitorReads)
bind("E", focusMonitor(1), monitorReads)
-- cmd.moveToMonitor only takes a direction, which finds nothing when monitors are stacked
local function moveWindowToMonitor(step)
  return function(ctx)
    local monitor = slots.otherMonitor(ctx.monitors, step)
    if monitor == nil or ctx.windowId == nil then
      return
    end
    for _, row in ctx.workspaces or {} do
      if row.monitor == monitor.id and row.visible then
        wm.dispatch("window", "move-to-workspace", ctx.windowId, row.name)
        wm.dispatch("window", "focus", ctx.windowId)
        return
      end
    end
  end
end
bind("Shift+Q", moveWindowToMonitor(-1), monitorReads)
bind("Shift+E", moveWindowToMonitor(1), monitorReads)

-- not by displayName: every monitor has a workspace labelled 1
local function workspaceRow(ctx, name)
  for _, row in ctx.workspaces or {} do
    if row.name == name then
      return row
    end
  end
  return nil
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
  if native.land(event.id, event.focusTarget) then
    return
  end
  if isEmpty(workspaceRow(event, event.name)) and not finderHasWindows(event) then
    -- activate, not open: open would make Finder spawn a new window
    wm.launch({ "/usr/bin/osascript", "-e", 'tell application "Finder" to activate' })
  end
end, { reads = { "workspaces", "windows", "details", "focusTarget" } })

require("./shell/widgets/omni-quota/feed")()
require("./workspace-swap")(wm, bindCorner)
