-- overrides for the managed default/ profile, which omniwm replaces on every update
return {
    profile = "default",
    profiles = {
        default = {
            center = { "omni-quota" },
            -- default's list with active-window swapped for quota
            priority = {
                "workspaces", "app-menu", "apple-menu", "clock", "control-center", "omniwm", "hidden-bar",
                "battery-details", "wifi", "volume", "notifications", "scratchpads", "system-stats", "omni-quota", "media",
            },
        },
    },
}
