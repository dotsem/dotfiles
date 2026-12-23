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
    workspaceSwitchWrapAround = false,
    animationsEnabled = true,
    slideWorkspaceSwitches = true,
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
    -- no wrapping from the last workspace to the first; init.luau caps it at niri's n+1
    workspaceSwipeEdgeBehavior = "none",
  },
  -- transparent, so the desktop wallpaper shows behind the overview instead of a tint
  overview = { backdrop = { red = 0, green = 0, blue = 0, alpha = 0 } },
  workspaceBar = { showFloatingWindows = true },
  hotkeys = hotkeys,
  workspaces = {
    {
      id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
      layoutType = "niri",
      monitorAssignment = {
        type = "main",
      },
      name = "1",
    },
    {
      id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
      layoutType = "niri",
      monitorAssignment = {
        type = "main",
      },
      name = "2",
    },
    {
      id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
      layoutType = "niri",
      monitorAssignment = {
        type = "main",
      },
      name = "3",
    },
    {
      id = "248AA883-2261-4D45-943C-79C0E46A232B",
      layoutType = "niri",
      monitorAssignment = {
        type = "main",
      },
      name = "4",
    },
    {
      id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
      layoutType = "niri",
      monitorAssignment = {
        type = "main",
      },
      name = "5",
    },
    {
      id = "5953F2BF-A378-4266-91B2-287174C4FA4D",
      layoutType = "niri",
      monitorAssignment = {
        type = "secondary",
      },
      name = "6",
    },
    {
      id = "A7D5E104-6985-4516-8ED5-07F144F2A33D",
      layoutType = "niri",
      monitorAssignment = {
        type = "secondary",
      },
      name = "7",
    },
    {
      id = "0E18F6B0-345A-4078-8B21-33641F07A861",
      layoutType = "niri",
      monitorAssignment = {
        type = "tertiary",
      },
      name = "8",
    },
    {
      id = "8D4D711C-2B2F-4FEC-86BF-FA952037738A",
      layoutType = "niri",
      monitorAssignment = {
        type = "tertiary",
      },
      name = "9",
    },
  },
  clipboard = {
    historyEnabled = true,
  },
  routing = {
    arrangements = {
      {
        id = "A6580AB7-B3B0-4F01-887C-936869C3B94F",
        monitors = {
          {
            gridColumn = 0,
            gridRow = 0,
            monitorDisplayUUID = "E2961877-5CFC-4BD9-85A6-402D9791F5CE",
            monitorName = "MD20641",
          },
          {
            gridColumn = 0,
            gridRow = 1,
            monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
            monitorName = "Built-in Retina Display",
          },
        },
      },
    },
    mode = "custom",
  },
}
