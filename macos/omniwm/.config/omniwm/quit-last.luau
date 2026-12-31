-- macOS keeps an app running after its last window closes, and many apps only hide that window.
-- Closing the last one quits the app instead, as on linux, unless it's on the keep list.
-- finder draws the desktop, and omniwm's settings window belongs to the window manager itself
local NEVER = { "com.apple.finder", "com.barut.OmniWM" }

-- terminate is the same request as Cmd+Q, so an app can still ask about unsaved work. Unlike
-- applescript's quit it needs no automation permission per app
local QUIT = 'function run(a) { ObjC.import("AppKit"); '
  .. "$.NSRunningApplication.runningApplicationsWithBundleIdentifier(a[0]).js.forEach(app => app.terminate) }"

return function(wm, keep)
  -- returns whether it took over the close
  return function(ctx)
    local app = ctx.bundleId
    if ctx.windowId == nil or app == nil or app == "" or ctx.windows == nil then
      return false
    end
    -- a cut-off list could hide the app's other windows
    if ctx.truncated and ctx.truncated.windows then
      return false
    end
    if table.find(NEVER, app) or table.find(keep, app) then
      return false
    end
    for _, w in ctx.windows do
      if w.bundleId == app and w.id ~= ctx.windowId then
        return false
      end
    end
    wm.launch({ "/usr/bin/osascript", "-l", "JavaScript", "-e", QUIT, "--", app })
    return true
  end
end
