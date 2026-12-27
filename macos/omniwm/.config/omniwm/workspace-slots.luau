-- Lookups for "every monitor has its own workspaces". Workspace rows arrive in workspace order,
-- monitor rows from left to right, both need the "details" read.
local slots = {}

local function onMonitor(rows, monitorId)
  local list = {}
  for _, row in rows or {} do
    if row.monitor == monitorId then
      table.insert(list, row)
    end
  end
  return list
end

function slots.firstEmpty(rows, monitorId)
  for _, row in onMonitor(rows, monitorId) do
    if row.windowCounts and row.windowCounts.total == 0 then
      return row
    end
  end
  return nil
end

-- nil past the monitor's first or last workspace
function slots.neighbour(rows, current, step)
  local list = onMonitor(rows, current.monitor)
  for i, row in list do
    if row.name == current.name then
      return list[i + step]
    end
  end
  return nil
end

-- the current monitor's nth workspace; nil past its last, or when you're already on it
function slots.nth(rows, current, n)
  local row = onMonitor(rows, current.monitor)[n]
  return if row and row.name ~= current.name then row else nil
end

-- nil past the first or last monitor
function slots.otherMonitor(monitors, step)
  local list = monitors or {}
  for i, monitor in list do
    if monitor.current then
      return list[i + step]
    end
  end
  return nil
end

-- Frames count up from the main monitor's bottom left, the cursor down from its top left.
function slots.cursorCentre(monitors, target)
  for _, monitor in monitors or {} do
    if monitor.main and monitor.frame and target.frame then
      local frame = target.frame
      return { x = frame.x + frame.width / 2, y = monitor.frame.height - (frame.y + frame.height / 2) }
    end
  end
  return nil
end

local WARP_CURSOR = 'function run(a) { ObjC.import("CoreGraphics"); '
  .. "$.CGWarpMouseCursorPosition({ x: Number(a[0]), y: Number(a[1]) }) }"

function slots.warpCursor(point)
  -- without the "--", osascript reads the negative x of a monitor on the left as an option
  return { "/usr/bin/osascript", "-l", "JavaScript", "-e", WARP_CURSOR, "--", tostring(point.x), tostring(point.y) }
end

return slots
