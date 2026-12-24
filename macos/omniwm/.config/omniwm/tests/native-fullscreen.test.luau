-- run: nix run nixpkgs#luau -- tests/native-fullscreen.test.luau
local nativeFullscreen = require("../native-fullscreen")

local function check(name, expected, actual)
  assert(expected == actual, `{name}: expected {expected}, got {actual}`)
  print("ok   " .. name)
end

-- records dispatches as text; launch and timer callbacks run when the test says so
local function fakeWm()
  local fake = { log = {}, launched = {}, timers = {}, listeners = {} }
  fake.cmd = {
    focus = function(direction) return "focus " .. direction end,
    closeFocusedWindow = function() return "close focused" end,
    toggleNativeFullscreen = function() return "toggle native" end,
  }
  function fake.dispatch(...)
    local parts = {}
    for _, part in { ... } do
      table.insert(parts, if type(part) == "table" then `[{part.targetOf} {part.nativeFullscreen}]` else part)
    end
    table.insert(fake.log, table.concat(parts, " "))
  end
  function fake.launch(_, callback) table.insert(fake.launched, callback) end
  function fake.timer(_, callback)
    local timer = { cancelled = false, fire = callback }
    timer.cancel = function() timer.cancelled = true end
    table.insert(fake.timers, timer)
    return timer
  end
  function fake.on(name, callback) fake.listeners[name] = callback end
  function fake.said() return table.concat(fake.log, ", ") end
  return fake
end

local rows = { { id = "tile" }, { id = "video", fullscreen = "native" }, { id = "big", fullscreen = "omniwm" } }
local function context(focused, native)
  return {
    windowId = focused, workspace = "3", workspaceWindows = rows, workspaces = { { id = "ws3", name = "3" } },
    focusTarget = { id = focused, nativeFullscreen = native or false },
  }
end

-- A/D
local wm = fakeWm()
nativeFullscreen(wm).focus("right")({ workspaceWindows = { { id = "tile" } }, focusTarget = { id = "tile" } })
check("no native window: plain focus", "focus right", wm.said())
check("no native window: no process spawned", 0, #wm.launched)

wm = fakeWm()
nativeFullscreen(wm).focus("right")(context("tile"))
wm.launched[1](nil, context("video", true))
check("placeholder: brings the window forward", "focus right, window focus video [ws3 true]", wm.said())

wm = fakeWm()
nativeFullscreen(wm).focus("left")(context("tile"))
wm.launched[1](nil, context("big"))
check("normal neighbour: nothing extra", "focus left", wm.said())

wm = fakeWm()
nativeFullscreen(wm).focus("left")(context("video", true))
wm.launched[1](nil, context("video", true))
check("leaving fullscreen never bounces back", "focus left", wm.said())

-- leaving fullscreen within the row: cmd.focus never raises, so macOS would stay in the fullscreen Space
local function row(focused, windowId)
  return {
    windowId = windowId, workspace = "3", workspaces = { { id = "ws3", name = "3" } },
    focusTarget = { id = focused, nativeFullscreen = true },
    workspaceWindows = {
      { id = "editor", column = 1, focusRank = 2 },
      { id = "video", column = 2, fullscreen = "native", focusRank = 0 },
      { id = "hidden", column = 3, minimized = true, focusRank = 1 },
      { id = "never", column = 3 },
      { id = "older", column = 3, focusRank = 9 },
      { id = "recent", column = 3, focusRank = 4 },
      { id = "film", column = 4, fullscreen = "native", focusRank = 5 },
      { id = "floating", floating = true, focusRank = 3 },
    },
  }
end
local function leave(direction, ctx)
  local fake = fakeWm()
  nativeFullscreen(fake).focus(direction)(ctx)
  return fake.said()
end
check("leaving left: raises the neighbour", "window focus editor", leave("left", row("video", "video")))
check("leaving right: the column's most recent window", "window focus recent", leave("right", row("video", "video")))
check("leaving: works without a focused window id", "window focus editor", leave("left", row("video")))
check("leaving: from the second fullscreen window", "window focus recent", leave("left", row("film", "film")))
check("leaving: the row's edge falls back", "focus right", leave("right", row("film", "film")))
check("from a normal window: plain focus", "focus right", leave("right", row("editor", "editor")))

-- W/S
wm = fakeWm()
local switch = nativeFullscreen(wm)
check("switch: lands on the window", true, switch.land("ws3", { id = "video", nativeFullscreen = true }))
check("switch: checked focus", "window focus video [ws3 true]", wm.said())
check("switch: normal window", false, switch.land("ws3", { id = "tile", nativeFullscreen = false }))
check("switch: empty workspace", false, switch.land("ws3", nil))

-- Escape
for _, id in { "tile", "big" } do
  wm = fakeWm()
  nativeFullscreen(wm).close(context(id))
  check("close: direct for " .. id, "close focused", wm.said())
end

wm = fakeWm()
local closer = nativeFullscreen(wm)
local exited = wm.listeners["window.fullscreen"]
closer.close(context("video", true))
check("close: leaves fullscreen first", "toggle native", wm.said())
closer.close(context("video", true))
check("close: a second press does not toggle back", "toggle native", wm.said())
exited({ id = "other", fullscreen = false })
exited({ id = "video", fullscreen = true })
check("close: ignores other events", "toggle native", wm.said())
exited({ id = "video", fullscreen = false })
check("close: closes after the exit", "toggle native, window close video", wm.said())
check("close: expiry cancelled", true, wm.timers[1].cancelled)
exited({ id = "video", fullscreen = false })
check("close: only once", "toggle native, window close video", wm.said())

wm = fakeWm()
nativeFullscreen(wm).close(context("video", true))
wm.timers[1].fire()
wm.listeners["window.fullscreen"]({ id = "video", fullscreen = false })
check("close: a late manual exit keeps the window", "toggle native", wm.said())
