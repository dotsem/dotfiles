-- run: nix run nixpkgs#luau -- tests/workspace-slots.test.luau
local slots = require("../workspace-slots")

local function check(name, expected, actual)
  assert(expected == actual, `{name}: expected {expected}, got {actual}`)
  print("ok   " .. name)
end

local function workspace(number, monitor, windows)
  return { name = tostring(number), number = number, monitor = monitor, windowCounts = { total = windows } }
end

local function nameOf(row)
  return row and row.name
end

local laptop, external = "display:1", "display:3"
local rows = {
  workspace(1, laptop, 2), workspace(2, laptop, 0), workspace(3, laptop, 1), workspace(4, laptop, 0), workspace(5, laptop, 0),
  workspace(11, external, 0), workspace(12, external, 0),
}

check("first empty one fills a gap", "2", nameOf(slots.firstEmpty(rows, laptop)))
check("an empty monitor starts at its own first", "11", nameOf(slots.firstEmpty(rows, external)))
check("a full monitor has none", nil, slots.firstEmpty({ workspace(1, laptop, 1) }, laptop))
check("unknown monitor", nil, slots.firstEmpty(rows, "display:9"))
check("no rows", nil, slots.firstEmpty(nil, laptop))

check("next on the same monitor", "2", nameOf(slots.neighbour(rows, rows[1], 1)))
check("previous on the same monitor", "1", nameOf(slots.neighbour(rows, rows[2], -1)))
check("stops before the first", nil, slots.neighbour(rows, rows[1], -1))
check("walks on through empty ones", "5", nameOf(slots.neighbour(rows, rows[4], 1)))
check("stops after the monitor's last", nil, slots.neighbour(rows, rows[5], 1))
check("never crosses to another monitor", nil, slots.neighbour(rows, rows[6], -1))
check("undocked numbers continue after a gap", "11", nameOf(slots.neighbour(
  { workspace(10, laptop, 1), workspace(11, laptop, 0) }, workspace(10, laptop, 1), 1)))

check("slot counts on the current monitor", "3", nameOf(slots.nth(rows, rows[1], 3)))
check("slot on another monitor starts at its own first", "11", nameOf(slots.nth(rows, rows[7], 1)))
check("slot you're already on", nil, slots.nth(rows, rows[2], 2))
check("slot past the monitor's last", nil, slots.nth(rows, rows[6], 3))
check("slot without rows", nil, slots.nth(nil, rows[1], 1))

local monitors = { { id = "a" }, { id = "b", current = true }, { id = "c" } }
check("next monitor", "c", slots.otherMonitor(monitors, 1).id)
check("previous monitor", "a", slots.otherMonitor(monitors, -1).id)
check("stops at the last monitor", nil, slots.otherMonitor({ { id = "a" }, { id = "b", current = true } }, 1))
check("stops at the first monitor", nil, slots.otherMonitor({ { id = "a", current = true }, { id = "b" } }, -1))
check("single monitor", nil, slots.otherMonitor({ { id = "a", current = true } }, 1))
check("no monitors", nil, slots.otherMonitor(nil, 1))

local function display(id, x, y, width, height, main)
  return { id = id, main = main, frame = { x = x, y = y, width = width, height = height } }
end
local above = { display("external", -78, 1169, 1920, 1080), display("laptop", 0, 0, 1800, 1169, true) }
check("cursor x on a monitor above", 882, slots.cursorCentre(above, above[1]).x)
check("cursor y on a monitor above", -540, slots.cursorCentre(above, above[1]).y)
check("cursor y on the main monitor", 584.5, slots.cursorCentre(above, above[2]).y)
check("no frames read", nil, slots.cursorCentre({ { id = "a", main = true } }, { id = "a" }))

local left = display("left", -1920, 0, 1920, 1080)
local warp = slots.warpCursor(slots.cursorCentre({ left, above[2] }, left))
check("a monitor on the left: osascript doesn't take -960 for an option", "-- -960 629", table.concat(warp, " ", #warp - 2))
