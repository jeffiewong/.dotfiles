local wezterm = require("wezterm")
local icons = wezterm.nerdfonts

local M = {}

-- Catppuccin Mocha
M.palette = {
  rosewater = "#f5e0dc",
  flamingo = "#f2cdcd",
  pink = "#f5c2e7",
  mauve = "#cba6f7",
  red = "#f38ba8",
  maroon = "#eba0ac",
  peach = "#fab387",
  yellow = "#f9e2af",
  lavender = "#b4befe",
  text = "#cdd6f4",
  surface1 = "#45475a",
  base = "#1e1e2e",
}
local palette = M.palette

-- WezTerm doesn't draw the window background behind the tab bar, so the bar needs its own opacity
local function bar_background(opacity)
  local r, g, b = wezterm.color.parse(palette.base):srgba_u8()
  return ("rgba(%d, %d, %d, %.2f)"):format(r, g, b, opacity)
end

function M.colors(opacity)
  local background = bar_background(opacity)
  return {
    tab_bar = {
      background = background,
      active_tab = { bg_color = background, fg_color = palette.peach, italic = true },
    },
    visual_bell = palette.surface1,
  }
end

-- Matched against the exact program name. Shells and programs not listed get a terminal icon.
local program_icons = {
  vi = icons.dev_vim,
  vim = icons.dev_vim,
  nvim = icons.dev_vim,
  ssh = icons.md_remote_desktop,
  btop = icons.md_monitor_eye,
  btop4win = icons.md_monitor_eye,
  htop = icons.md_monitor_eye,
  claude = icons.md_asterisk,
  lazygit = icons.dev_git,
  yazi = icons.md_folder,
  python = icons.dev_python,
  node = icons.md_nodejs,
}

-- Program names --------------------------------------------------------------

-- The shell runs this to draw its prompt, so it never counts as the running program
local prompt_program = "starship"

local function base_name(path)
  return (path:gsub("^.*[/\\]", ""):gsub("%.[eE][xX][eE]$", ""))
end

local processes = { read_at = 0, shells = {} }
local shell_pids = {}

local function contains(process, pid)
  if process.pid == pid then
    return true
  end
  for _, child in pairs(process.children) do
    if contains(child, pid) then
      return true
    end
  end
  return false
end

local function find_shell(pane_id)
  -- Reading the process list takes about 10 ms, so all tabs in a redraw share one. A new tab needs a
  -- fresh list, because its shell may have started after the last read.
  local now = os.time()
  if processes.read_at ~= now or not shell_pids[pane_id] then
    processes.read_at = now
    processes.shells = wezterm.procinfo.get_info_for_pid(wezterm.procinfo.pid()).children
  end
  if not shell_pids[pane_id] then
    local foreground = wezterm.mux.get_pane(pane_id):get_foreground_process_info()
    for pid, shell in pairs(processes.shells) do
      if foreground and contains(shell, foreground.pid) then
        shell_pids[pane_id] = pid
      end
    end
  end
  return processes.shells[shell_pids[pane_id]]
end

-- WezTerm's foreground process is the newest one in the tab, which may be a helper that Neovim or
-- Claude started. This finds the program that was launched from the shell instead.
local function launched_program(pane)
  local shell = find_shell(pane.pane_id)
  if not shell then
    return pane.foreground_process_name or ""
  end
  local launched
  for _, child in pairs(shell.children) do
    local is_newest = not launched or child.start_time > launched.start_time
    if is_newest and base_name(child.executable) ~= prompt_program then
      launched = child
    end
  end
  return (launched or shell).executable
end

local function program_name(pane)
  local name = base_name(launched_program(pane))
  if name == "wsl" then
    -- Windows can't see programs inside WSL, so wezterm.sh reports the command line
    local command = (pane.user_vars.WEZTERM_PROG or ""):match("^%S+")
    return command and base_name(command) or name
  end
  return name
end

-- Tabs -----------------------------------------------------------------------

local function has_unseen_output(tab)
  for _, pane in ipairs(tab.panes) do
    if pane.has_unseen_output then
      return true
    end
  end
  return false
end

local function tab_title(tab)
  local pane = tab.active_pane
  local program = program_name(pane)
  local parts = {}

  if not tab.is_active and has_unseen_output(tab) then
    table.insert(parts, icons.md_bell_ring_outline)
  end
  table.insert(parts, program_icons[program] or icons.dev_terminal)
  if pane.title:find("^Copy mode:") then
    table.insert(parts, icons.md_content_copy)
  end
  if pane.is_zoomed then
    table.insert(parts, icons.cod_zoom_in)
  end
  table.insert(parts, tab.tab_title ~= "" and tab.tab_title or program)

  return table.concat(parts, " ")
end

local function format_tab(tab, _, _, config, _, max_width)
  local background = bar_background(config.window_background_opacity)
  local title = tab_title(tab)
  local number = tostring(tab.tab_index + 1)

  -- WezTerm cuts off anything past max_width, so leave room for the number, spaces and rounded edges.
  -- The count must be exact, because WezTerm calls this again with max_width set to the resulting width.
  local title_width = max_width - #number - (tab.is_active and 4 or 5)
  if wezterm.column_width(title) > title_width then
    title = wezterm.truncate_right(title, math.max(title_width - 2, 0)) .. ".."
  end

  if tab.is_active then
    return {
      { Background = { Color = background } },
      { Foreground = { Color = palette.mauve } },
      { Text = title .. " " },
      { Background = { Color = palette.mauve } },
      { Foreground = { Color = palette.base } },
      { Text = " " .. number },
      { Background = { Color = background } },
      { Foreground = { Color = palette.mauve } },
      { Text = icons.ple_right_half_circle_thick .. " " },
    }
  end
  return {
    { Background = { Color = background } },
    { Foreground = { Color = palette.surface1 } },
    { Text = icons.ple_left_half_circle_thick },
    { Background = { Color = palette.surface1 } },
    { Foreground = { Color = palette.text } },
    { Text = title .. " " },
    { Background = { Color = palette.lavender } },
    { Foreground = { Color = palette.base } },
    { Text = " " .. number },
    { Background = { Color = background } },
    { Foreground = { Color = palette.lavender } },
    { Text = icons.ple_right_half_circle_thick .. " " },
  }
end

-- CPU and memory -------------------------------------------------------------

local sysstat_exe = wezterm.config_dir .. "\\sysstat.exe" -- built from sysstat.c
local stats = { read_at = 0 }

local function read_stats()
  -- CPU needs two samples, so retry after 1 second until there is a reading
  local now = os.time()
  if now - stats.read_at < (stats.cpu and 5 or 1) then
    return
  end
  stats.read_at = now -- set before waiting, so other windows don't start a second read
  stats.cpu, stats.memory = nil, nil

  -- run_child_process raises an error if the program is missing, which would blank the whole bar
  local ok, success, stdout = pcall(wezterm.run_child_process, { sysstat_exe })
  if not (ok and success) then
    return
  end
  local idle, total, free_memory, total_memory = stdout:match("(%d+) (%d+) (%d+) (%d+)")
  local ticks = { idle = tonumber(idle), total = tonumber(total) }
  local previous = stats.ticks
  if previous and ticks.total > previous.total then
    stats.cpu = math.floor((1 - (ticks.idle - previous.idle) / (ticks.total - previous.total)) * 100)
  end
  stats.memory = math.floor((1 - tonumber(free_memory) / tonumber(total_memory)) * 100)
  stats.ticks = ticks
end

-- Status ---------------------------------------------------------------------

local function left_status(window, background)
  local label, color = window:active_workspace(), palette.pink
  if window:active_key_table() then
    label, color = window:active_key_table(), palette.flamingo
  elseif window:leader_is_active() then
    label, color = "leader", palette.rosewater
  end

  return {
    { Attribute = { Intensity = "Bold" } },
    { Background = { Color = background } },
    { Text = " " },
    { Foreground = { Color = color } },
    { Text = icons.ple_left_half_circle_thick },
    { Background = { Color = color } },
    { Foreground = { Color = palette.surface1 } },
    { Text = icons.cod_terminal_tmux .. " " },
    { Background = { Color = palette.surface1 } },
    { Foreground = { Color = color } },
    { Text = " " .. label .. " " },
    { Background = { Color = background } },
    { Foreground = { Color = palette.surface1 } },
    { Text = icons.ple_right_half_circle_thick .. " " },
  }
end

local function right_status(background)
  local blocks = {
    { icon = icons.md_chip, color = palette.red, text = (stats.cpu or "--") .. " %" },
    { icon = icons.md_memory, color = palette.maroon, text = (stats.memory or "--") .. " %" },
    { icon = icons.md_account, color = palette.peach, text = os.getenv("USERNAME"), icon_color = palette.surface1 },
    { icon = icons.md_calendar_clock, color = palette.yellow, text = wezterm.strftime("%Y-%m-%d %H:%M") },
  }

  local items = {}
  for _, block in ipairs(blocks) do
    for _, item in ipairs({
      { Text = " " },
      { Background = { Color = background } },
      { Foreground = { Color = block.color } },
      { Text = icons.ple_left_half_circle_thick },
      { Background = { Color = block.color } },
      { Foreground = { Color = block.icon_color or palette.base } },
      { Text = block.icon .. " " },
      { Background = { Color = palette.surface1 } },
      { Foreground = { Color = palette.text } },
      { Text = " " .. block.text },
      { Background = { Color = background } },
      { Foreground = { Color = palette.surface1 } },
      { Text = icons.ple_right_half_circle_thick },
    }) do
      table.insert(items, item)
    end
  end
  return items
end

-- Setup ----------------------------------------------------------------------

function M.apply_to_config(config)
  config.use_fancy_tab_bar = false
  config.show_new_tab_button_in_tab_bar = false
  config.switch_to_last_active_tab_when_closing_tab = true
  config.tab_max_width = 35

  wezterm.on("format-tab-title", format_tab)
  wezterm.on("update-status", function(window)
    read_stats()
    local background = bar_background(window:effective_config().window_background_opacity)
    window:set_left_status(wezterm.format(left_status(window, background)))
    window:set_right_status(wezterm.format(right_status(background)))
  end)
end

return M
