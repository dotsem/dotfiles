-- overrides for the managed default/ profile, which omniwm replaces on every update
return {
    profile = "default",
    profiles = {
        default = {
            -- order follows [bar.taskbar] in linux/noctalia, after the macos menus
            leading = { "apple-menu", "app-menu", "omniwm", "control-center", "workspaces", "scratchpads" },
            center = { "media" },
            trailing = {
                "omni-quota", "system-stats", "clock", "notifications", "wifi", "bluetooth", "volume", "battery-details",
            },
            -- default's list without active-window, plus quota and bluetooth
            priority = {
                "workspaces", "app-menu", "apple-menu", "clock", "control-center", "omniwm", "hidden-bar",
                "battery-details", "wifi", "bluetooth", "volume", "notifications", "scratchpads", "system-stats", "omni-quota",
                "media",
            },
        },
    },
}
