-- run: nix run nixpkgs#luau -- tests/quit-last.test.luau
local quitLast = require("../quit-last")
local fakeWm = require("./fake-wm")

local function check(name, expected, actual)
  assert(expected == actual, `{name}: expected {expected}, got {actual}`)
  print("ok   " .. name)
end

local KEEP = { "test.background" }

-- closes window "w" of the given app, with the other windows as { id = app }
local function close(app, others, change)
  local wm = fakeWm()
  local ctx = { windowId = "w", bundleId = app, windows = { { id = "w", bundleId = app } } }
  for id, bundleId in others or {} do
    table.insert(ctx.windows, { id = id, bundleId = bundleId })
  end
  if change then
    change(ctx)
  end
  return quitLast(wm, KEEP)(ctx), wm.commands
end

local quits, commands = close("test.editor")
check("last window: handled", true, quits)
check("last window: one quit", 1, #commands)
check("last window: names the app", "-- test.editor", string.match(commands[1], "%-%- [%w%.]+$"))

quits, commands = close("test.editor", { x = "test.other" })
check("other apps' windows don't count", true, quits)

quits, commands = close("test.editor", { x = "test.editor" })
check("another window left: only closes", false, quits)
check("another window left: no quit", 0, #commands)

check("app on the keep list", false, (close("test.background")))
check("finder draws the desktop", false, (close("com.apple.finder")))
check("omniwm's own window", false, (close("com.barut.OmniWM")))
check("app without a bundle id", false, (close(nil)))
check("empty bundle id", false, (close("")))
check("no focused window", false, (close("test.editor", nil, function(ctx) ctx.windowId = nil end)))
check("windows not read", false, (close("test.editor", nil, function(ctx) ctx.windows = nil end)))
check("incomplete window list", false, (close("test.editor", nil, function(ctx) ctx.truncated = { windows = true } end)))
