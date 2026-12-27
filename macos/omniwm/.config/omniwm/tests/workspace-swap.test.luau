-- run: nix run nixpkgs#luau -- tests/workspace-swap.test.luau
local swap = require("../workspace-swap")
local fakeWm = require("./fake-wm")

local function check(name, expected, actual)
  assert(expected == actual, `{name}: expected {expected}, got {actual}`)
  print("ok   " .. name)
end

-- workspaces 1 and 2 on the laptop, 11 on the external; "w" is the focused window on 1
local function context(options)
  local current = options.current or "1"
  local function workspace(name, monitor, total)
    return { id = "id" .. name, name = name, monitor = monitor, current = name == current, windowCounts = { total = total } }
  end
  local windows = {}
  if options.source ~= 0 then
    table.insert(windows, { id = "w", workspace = "1", column = 1 })
  end
  if options.target then
    table.insert(windows, { id = "other", workspace = "2", column = 1, fullscreen = "native" })
  end
  return {
    focusTarget = { id = "w" },
    monitors = { { id = "laptop", current = true }, { id = "external" } },
    workspaces = {
      workspace("1", "laptop", options.source or 1),
      workspace("2", "laptop", options.target or 0),
      workspace("11", "external", 0),
    },
    windows = windows,
  }
end

local function setup()
  local wm, binds = fakeWm(), {}
  swap(wm, function(key, action) binds[key] = action end)
  return wm, binds
end

local CLI = "/opt/homebrew/bin/omniwmctl workspace move-windows "
local moved = { status = "exited", code = 0 }
local refused = { status = "exited", code = 1 }
local oneByOne = "workspace focus-name 2, window move-to-workspace w 2, window focus w"

local wm, binds = setup()
binds.S(context({}))
check("empty neighbour: moves the workspace in one go", CLI .. "1 2", table.concat(wm.commands, ", "))
check("empty neighbour: nothing else until that finishes", "", wm.said())
wm.launched[1](moved, context({ source = 0, current = "2" }))
check("empty neighbour: follows the windows", "workspace focus-name 2", wm.said())

wm, binds = setup()
binds.S(context({}))
wm.launched[1](refused, context({}))
check("refused: moves window by window", oneByOne, wm.said())
check("refused: doesn't ask again", 1, select(2, string.gsub(table.concat(wm.commands, "\n"), "move%-windows", "")))

wm, binds = setup()
binds.S(context({}))
wm.launched[1]({ status = "launch-failed" }, context({}))
check("no omniwmctl: moves window by window", oneByOne, wm.said())

wm, binds = setup()
binds.S(context({}))
wm.launched[1](refused, context({ current = "11" }))
check("refused after you switched away: leaves everything alone", "", wm.said())

wm, binds = setup()
binds.E(context({}))
check("other monitor: raw name, not the repeated label", CLI .. "1 11", table.concat(wm.commands, ", "))

wm, binds = setup()
binds.S(context({ target = 1 }))
check("occupied neighbour: still swaps, never merges", oneByOne, wm.said())

wm, binds = setup()
binds.S(context({ source = 0 }))
check("empty workspace: only the focus moves", "workspace focus-name 2", wm.said())
check("empty workspace: nothing to launch", 0, #wm.commands)

wm, binds = setup()
binds["2"](context({}))
check("number, empty slot: moves the workspace in one go", CLI .. "1 2", table.concat(wm.commands, ", "))

wm, binds = setup()
binds["2"](context({ target = 1 }))
check("number, occupied slot: swaps, never merges", oneByOne, wm.said())

wm, binds = setup()
binds["1"](context({}))
binds["0"](context({}))
check("number of this workspace or a missing one: no dispatch", "", wm.said())
check("number of this workspace or a missing one: no launch", 0, #wm.commands)
