-- run: nix run nixpkgs#luau -- tests/pin.test.luau
local pin = require("../pin")
local fakeWm = require("./fake-wm")

local function check(name, expected, actual)
  assert(expected == actual, `{name}: expected {expected}, got {actual}`)
  print("ok   " .. name)
end

local frame = { x = 10, y = 20, width = 300, height = 200 }
local function context(window)
  window.id = "w"
  window.frame = frame
  return { windowId = "w", windows = { { id = "other", floating = true, scratchpadSlot = 1 }, window } }
end

-- pins a window, forgets that part of the log, then unpins it
local function unpinAfter(window)
  local wm = fakeWm()
  local toggle = pin(wm).toggle
  toggle(context(window))
  table.clear(wm.log)
  toggle(context({ floating = true, manualOverride = "force-float", scratchpadSlot = 1 }))
  return wm.said()
end

local wm = fakeWm()
pin(wm).toggle(context({ floating = true }))
check("pin: joins the slot", "window assign-to-scratchpad w 1", wm.said())
wm.launched[1](nil, context({ floating = true, scratchpadSlot = 1, hiddenReason = "scratchpad" }))
check("pin: opens a closed slot", "window assign-to-scratchpad w 1, scratchpad toggle 1", wm.said())

wm = fakeWm()
pin(wm).toggle(context({ floating = true }))
wm.launched[1](nil, context({ floating = true, scratchpadSlot = 1 }))
check("pin: leaves an open slot open", "window assign-to-scratchpad w 1", wm.said())

wm = fakeWm()
pin(wm).toggle({ windows = {} })
check("no focused window", "", wm.said())
pin(wm).toggle(context({ floating = false, fullscreen = "native" }))
check("native fullscreen can't be pinned", "", wm.said())

local release = "window assign-to-scratchpad w 1"
local float, place = ", window toggle-floating w", ", window set-floating-frame w [10 20 300 200]"
check("unpin: a tiled window goes back to the row", release, unpinAfter({ floating = false }))
check("unpin: a window you floated stays floating", release .. float .. float .. place,
  unpinAfter({ floating = true, manualOverride = "force-float" }))
check("unpin: a window that floats by itself stays floating", release .. float .. place, unpinAfter({ floating = true }))

wm = fakeWm()
pin(wm).toggle(context({ floating = true, manualOverride = "force-float", scratchpadSlot = 1 }))
check("unpin: after a config reload it floats", release .. float .. float .. place, wm.said())

wm = fakeWm()
pin(wm).toggle(context({ floating = true, scratchpadSlot = 2 }))
check("a window from another slot moves over", release, wm.said())
