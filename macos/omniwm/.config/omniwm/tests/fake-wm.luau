-- stand-in for the omniwm global: records dispatches as text; launch and timer callbacks run
-- when the test says so
return function()
  local fake = { log = {}, launched = {}, commands = {}, timers = {}, listeners = {} }
  fake.cmd = {
    focus = function(direction) return "focus " .. direction end,
    closeFocusedWindow = function() return "close focused" end,
    toggleNativeFullscreen = function() return "toggle native" end,
    scratchpad = function(verb, slot) return `scratchpad {verb} {slot}` end,
  }
  local function text(part)
    if type(part) ~= "table" then
      return tostring(part)
    elseif part.width then
      return `[{part.x} {part.y} {part.width} {part.height}]`
    end
    return `[{part.targetOf} {part.nativeFullscreen}]`
  end
  function fake.dispatch(...)
    local parts = {}
    for _, part in { ... } do
      table.insert(parts, text(part))
    end
    table.insert(fake.log, table.concat(parts, " "))
  end
  function fake.launch(argv, callback)
    table.insert(fake.commands, table.concat(argv, " "))
    table.insert(fake.launched, callback)
  end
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
