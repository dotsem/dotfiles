-- OmniWM 0.9.5 settings, mirroring linux/niri. Shortcuts live in init.luau.
-- Saving from OmniWM's Settings window rewrites this file and drops these comments.

-- Every default that grabs plain Option (both sides) is freed: Right Option is AltGr in the
-- Belgian PC layout, and init.luau binds only Left Option. Ids are from v0.9.5's ActionCatalog;
-- an unknown id makes OmniWM reject the whole file, so don't add guesses here.
local unassign = {
  "workspaceBackAndForth", "focusPrevious",
  "moveWindowToWorkspaceUp", "moveWindowToWorkspaceDown",
  "moveColumnToWorkspaceUp", "moveColumnToWorkspaceDown",
  "focus.left", "focus.right", "focus.up", "focus.down",
  "move.left", "move.right", "move.up", "move.down",
  "focusColumnFirst", "focusColumnLast",
  "moveColumn.left", "moveColumn.right", "moveColumnToFirst", "moveColumnToLast",
  "toggleColumnTabbed", "cycleSizeForward", "cycleSizeBackward",
  "toggleContainerFullPrimarySpan", "expandContainerToAvailablePrimarySpan",
  "resetWindowSecondarySpan",
  "resizeContainerPrimarySpan.shrink", "resizeContainerPrimarySpan.grow",
  "resizeWindowSecondarySpan.shrink", "resizeWindowSecondarySpan.grow",
  "balanceSizes", "undo", "redo",
  "openCommandPalette", "raiseAllFloatingWindows", "openMenuAnywhere", "toggleWorkspaceLayout",
}
-- zero-based: switchWorkspace.0 is workspace 1
for i = 0, 8 do
  table.insert(unassign, "switchWorkspace." .. i)
  table.insert(unassign, "moveToWorkspace." .. i)
  table.insert(unassign, "focusColumn." .. i)
end

local hotkeys = {}
for _, id in unassign do
  table.insert(hotkeys, { id = id, binding = "Unassigned" })
end

-- 10 workspaces per monitor: 1-10 main, 11-20 secondary, 21-30 tertiary, all labelled 1-10.
-- OmniWM needs unique names; init.luau's number keys count per monitor. Without its monitor a
-- set moves in with another one's, after that one's own ten.
local workspaces = {}
for index, monitor in { "main", "secondary", "tertiary" } do
  for n = 1, 10 do
    local number = (index - 1) * 10 + n
    table.insert(workspaces, {
      id = string.format("AD36F001-C57E-41A5-AC1D-%012d", number),
      layoutType = "niri",
      monitorAssignment = { type = monitor },
      name = tostring(number),
      displayName = tostring(n),
    })
  end
end

return {
  general = {
    defaultLayoutType = "niri",
    workspaceAutoBackAndForth = true,
    workspaceSwitchWrapAround = false,
    animationsEnabled = true,
    slideWorkspaceSwitches = false,
    -- lets omniwmctl query and drive the running app
    ipcEnabled = true,
  },
  focus = {
    followsMouse = true,
    moveMouseToFocusedWindow = true,
    followsWindowToMonitor = true,
    -- niri's max-scroll-amount: a half-visible column at the screen edge never takes
    -- focus by hover, so the strip doesn't slide under the cursor mid-drag either
    followsMouseOnlyFullyVisible = true,
    edgeNavigationEnabled = false,
  },
  gaps = { size = 8 },
  niri = {
    centerFocusedColumn = "never",
    containerPrimarySpanPresets = { 1 / 3, 1 / 2, 2 / 3 },
    -- niri's empty default-column-width: let the app pick its width
    defaultContainerPrimarySpan = "app",
    -- niri never resizes columns behind your back: a lone window keeps its own width,
    -- and opening another doesn't shrink the existing ones
    singleWindowFit = "container_primary_span",
    keepExistingWindowWidth = true,
  },
  borders = {
    width = 4,
    -- #ff6a00
    color = { red = 1, green = 0x6a / 255, blue = 0, alpha = 1 },
  },
  -- its Option+` default sits on the ISO < key, which is AltGr+< (backslash)
  quakeTerminal = { enabled = false },
  -- niri muscle memory: 3 fingers sideways scrolls columns, 3 up/down switches workspaces,
  -- 4 up opens the overview. macOS's own 3/4-finger gestures are off in nix-config defaults.nix.
  gestures = {
    fingerCount = 3,
    workspaceSwipeEnabled = true,
    workspaceSwipeFingerCount = 3,
    workspaceSwipeAxis = "vertical",
    overviewGestureEnabled = true,
    overviewGestureFingerCount = 4,
    trackpadScrollStyle = "momentum",
    -- no wrapping from the last workspace to the first
    workspaceSwipeEdgeBehavior = "none",
  },
  -- opaque: with any transparency the open windows show through, blurred. It can't be an image.
  -- #19120d, the terminal's background
  overview = {
    backdrop = { red = 0x19 / 255, green = 0x12 / 255, blue = 0x0d / 255, alpha = 1 },
    -- fits three workspaces: one that is off screen has to scroll in and load its previews first
    zoom = 0.6,
  },
  workspaceBar = { showFloatingWindows = true },
  hotkeys = hotkeys,
  workspaces = workspaces,
  clipboard = {
    historyEnabled = true,
  },
  -- the arrangement lives in macos only. Place the screens there as a staircase, touching at the
  -- corners: omniwm hides a column that would slide onto a screen right beside it
  routing = { mode = "macOS" },
}
