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
bind("G", act.openApp("com.brave.Browser"))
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
