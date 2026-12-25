local wezterm = require("wezterm")
local tab_bar = require("tab_bar")
local act = wezterm.action
local callback = wezterm.action_callback

local M = {}

-- Actions --------------------------------------------------------------------

local copy_or_interrupt = callback(function(window, pane)
  if window:get_selection_text_for_pane(pane) ~= "" then
    window:perform_action(act.CopyTo("Clipboard"), pane)
    window:perform_action(act.ClearSelection, pane)
  else
    window:perform_action(act.SendKey({ key = "c", mods = "CTRL" }), pane)
  end
end)

local rename_workspace = act.PromptInputLine({
  description = "Enter new name for session",
  action = callback(function(window, _, name)
    if name then
      wezterm.mux.rename_workspace(window:mux_window():get_workspace(), name)
    end
  end),
})

local rename_tab = act.PromptInputLine({
  description = "Enter new name for tab",
  action = callback(function(window, _, name)
    if name then
      window:active_tab():set_title(name)
    end
  end),
})

local backgrounds = {
  { window_background_opacity = 1.0, win32_system_backdrop = "Disable" },
  { window_background_opacity = 0.8, win32_system_backdrop = "Acrylic" },
  { window_background_opacity = 0.9, win32_system_backdrop = "Disable" },
}

local cycle_background = callback(function(window)
  local overrides = window:get_config_overrides() or {}
  local current = 1
  for i, background in ipairs(backgrounds) do
    if overrides.window_background_opacity == background.window_background_opacity then
      current = i
    end
  end
  for option, value in pairs(backgrounds[current % #backgrounds + 1]) do
    overrides[option] = value
  end
  overrides.colors = tab_bar.colors(overrides.window_background_opacity)
  window:set_config_overrides(overrides)
end)

-- Shortcuts ------------------------------------------------------------------

function M.apply_to_config(config)
  config.leader = { key = "a", mods = "CTRL", timeout_milliseconds = 2000 }

  config.keys = {
    -- Clipboard
    { key = "c", mods = "CTRL", action = copy_or_interrupt },
    { key = "v", mods = "CTRL", action = act.PasteFrom("Clipboard") },
    { key = "[", mods = "LEADER", action = act.ActivateCopyMode },

    -- The leader hides Ctrl+A from programs, so pressing A after it sends the real one
    { key = "a", mods = "LEADER", action = act.SendKey({ key = "a", mods = "CTRL" }) },

    -- Workspaces
    { key = "S", mods = "LEADER|SHIFT", action = act.SwitchToWorkspace({ spawn = { domain = "DefaultDomain" } }) },
    { key = "s", mods = "LEADER", action = act.ShowLauncherArgs({ flags = "FUZZY|WORKSPACES" }) },
    { key = "$", mods = "LEADER|SHIFT", action = rename_workspace },

    -- Tabs
    { key = "c", mods = "LEADER", action = act.SpawnTab("CurrentPaneDomain") },
    { key = "w", mods = "LEADER", action = act.ShowTabNavigator },
    { key = "n", mods = "LEADER", action = act.ActivateTabRelative(1) },
    { key = "p", mods = "LEADER", action = act.ActivateTabRelative(-1) },
    { key = ",", mods = "LEADER", action = rename_tab },
    { key = "&", mods = "LEADER|SHIFT", action = act.CloseCurrentTab({ confirm = true }) },

    -- Panes
    { key = "|", mods = "LEADER|SHIFT", action = act.SplitPane({ direction = "Right", size = { Percent = 50 } }) },
    { key = "-", mods = "LEADER", action = act.SplitPane({ direction = "Down", size = { Percent = 50 } }) },
    { key = "z", mods = "LEADER", action = act.TogglePaneZoomState },
    { key = "{", mods = "LEADER|SHIFT", action = act.PaneSelect({ mode = "SwapWithActiveKeepFocus" }) },
    { key = "x", mods = "LEADER", action = act.CloseCurrentPane({ confirm = true }) },

    -- Window
    { key = "o", mods = "LEADER", action = cycle_background },
  }

  for i = 1, 9 do
    table.insert(config.keys, { key = tostring(i), mods = "LEADER", action = act.ActivateTab(i - 1) })
  end

  config.mouse_bindings = {
    { event = { Up = { streak = 1, button = "Left" } }, mods = "CTRL", action = act.OpenLinkAtMouseCursor },
  }
end

return M
