-- WezTerm config for Windows. Shortcuts are in keys.lua, the tab bar is in tab_bar.lua.

local wezterm = require("wezterm")
local keys = require("keys")
local tab_bar = require("tab_bar")

local config = wezterm.config_builder()
local palette = tab_bar.palette

-- Shell ----------------------------------------------------------------------

config.default_prog = { "pwsh.exe", "-NoLogo" }

-- Colors ---------------------------------------------------------------------

config.color_scheme = "Catppuccin Mocha"
config.colors = {
  tab_bar = {
    background = palette.base,
    active_tab = { bg_color = palette.base, fg_color = palette.peach, italic = true },
  },
  visual_bell = palette.surface1,
}

-- Font -----------------------------------------------------------------------

config.font = wezterm.font("JetBrainsMono Nerd Font Mono")
config.font_size = 11
config.adjust_window_size_when_changing_font_size = false

-- Window ---------------------------------------------------------------------

config.window_decorations = "RESIZE"
config.window_padding = { left = 3, right = 3, top = 10, bottom = 3 }
config.pane_focus_follows_mouse = true

-- Rendering ------------------------------------------------------------------

-- Set explicitly because the default has changed between releases
config.front_end = "OpenGL"
config.max_fps = 120
config.animation_fps = 30

-- Bell -----------------------------------------------------------------------

config.visual_bell = {
  target = "CursorColor",
  fade_in_function = "Constant",
  fade_in_duration_ms = 0,
  fade_out_function = "Constant",
  fade_out_duration_ms = 300,
}

keys.apply_to_config(config)
tab_bar.apply_to_config(config)

return config
