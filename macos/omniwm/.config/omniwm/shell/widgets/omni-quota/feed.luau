-- loaded by init.luau: quota.sh asks the claude and codex CLIs, the widget reads the shell variables
local wm = omniwm

local SCRIPT = "$HOME/.config/omniwm/shell/widgets/omni-quota/quota.sh"

local function refresh()
  for _, provider in { "claude", "codex" } do
    wm.launch({ "/bin/bash", "-c", 'exec /bin/bash "' .. SCRIPT .. '" ' .. provider }, function(result)
      local value = string.gsub(result.stdout, "%s+$", "")
      -- unset on failure: no number beats a stale one
      if value ~= "" then
        wm.dispatch("shell", "set", "quota_" .. provider, value)
      else
        wm.dispatch("shell", "unset", "quota_" .. provider)
      end
      wm.dispatch("shell", "set", "quota_updated", tostring(os.time()))
    end)
  end
end

return function()
  wm.command("Refresh AI quota", refresh, { fromWidgets = true })
  wm.timer({ afterSeconds = 1 }, refresh)
  wm.timer({ everySeconds = 300 }, refresh)
end
