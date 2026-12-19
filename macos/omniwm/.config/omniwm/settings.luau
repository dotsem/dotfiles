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

return {
  general = {
    defaultLayoutType = "niri",
    workspaceAutoBackAndForth = true,
  },
  focus = {
    followsMouse = true,
    moveMouseToFocusedWindow = true,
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
  },
  hotkeys = hotkeys,
}
