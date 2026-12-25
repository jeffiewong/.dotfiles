-- All additional debugging settings

-- "npm run dev" gives nested sessions: the launch, npm and the server.
local function focus_top_session()
  local dap = require("dap")
  local session = dap.session() or select(2, next(dap.sessions()))
  while session and session.parent do
    session = session.parent
  end
  if session then
    dap.set_session(session)
  end
  return session
end

local function stop()
  local session = focus_top_session()
  if session and session.config.request == "attach" then
    require("dap").disconnect({ terminateDebuggee = false })
  elseif session then
    require("dap").terminate({ hierarchy = true })
  end
end

local function restart()
  focus_top_session()
  require("dap").restart()
end

return {
  {
    "LazyVim/LazyVim",
    opts = {
      icons = {
        dap = {
          Breakpoint = { "●", "DapBreakpoint" },
          BreakpointCondition = { "", "DapBreakpointCondition" },
          BreakpointRejected = { "○", "DapBreakpointRejected" },
          LogPoint = { "◆", "DapLogPoint" },
          Stopped = { "➜", "DapStopped", "DapStoppedLine" },
        },
      },
    },
  },
  {
    "catppuccin/nvim",
    opts = {
      custom_highlights = function(colors)
        return {
          DapBreakpointRejected = { fg = colors.red },
          DapStopped = { fg = colors.yellow },
          DapStoppedLine = { bg = require("catppuccin.utils.colors").darken(colors.yellow, 0.2, colors.base) },
        }
      end,
    },
  },
  {
    "mfussenegger/nvim-dap",
    -- stylua: ignore
    keys = {
      { "<F5>", function() require("dap").continue() end, desc = "DAP Continue" },
      { "<F9>", function() require("dap").toggle_breakpoint() end, desc = "DAP Toggle Breakpoint" },
      { "<F10>", function() require("dap").step_over() end, desc = "DAP Step Over" },
      { "<F11>", function() require("dap").step_into() end, desc = "DAP Step Into" },
      { "<F12>", function() require("dap").step_out() end, desc = "DAP Step Out" },
      { "<S-F5>", stop, desc = "DAP Terminate" },
      { "<C-F5>", restart, desc = "DAP restart" },
      -- Shift+F5 and Ctrl+F5 when TERM is xterm-256color
      { "<F17>", stop, desc = "DAP Terminate" },
      { "<F29>", restart, desc = "DAP restart" },
      { "<leader>dt", stop, desc = "Terminate" },
    },
    init = function()
      if vim.fn.has("win32") == 0 then
        return
      end
      -- On exit, nvim-dap allows 0.1s to stop the program. Windows needs longer.
      -- Added in init to run before nvim-dap's own ExitPre.
      vim.api.nvim_create_autocmd("ExitPre", {
        callback = function()
          local dap = package.loaded.dap
          for _, session in pairs(dap and dap.sessions() or {}) do
            if session.config.request == "launch" then
              dap.set_session(session)
              stop()
              vim.wait(3000, function()
                return session.closed
              end)
            end
          end
        end,
      })
    end,
    opts = function()
      local dap = require("dap")
      -- Windows can't start Mason's js-debug-adapter.cmd by name.
      -- Not detached there, because that opens extra terminal windows.
      dap.adapters["pwa-node"].executable = {
        command = "node",
        args = { LazyVim.get_pkg_path("js-debug-adapter", "js-debug/src/dapDebugServer.js"), "${port}" },
        detached = vim.fn.has("win32") == 0,
      }
      for _, language in ipairs({ "typescript", "javascript", "typescriptreact", "javascriptreact" }) do
        table.insert(dap.configurations[language], 1, {
          type = "pwa-node",
          request = "launch",
          name = "Node: Launch (npm run dev)",
          runtimeExecutable = "npm",
          runtimeArgs = { "run", "dev" },
          cwd = function()
            return vim.fs.root(0, "package.json")
          end,
          skipFiles = { "<node_internals>/**" },
          sourceMaps = true,
          autoAttachChildProcesses = true,
          resolveSourceMapLocations = {
            "${workspaceFolder}/**",
            "!**/node_modules/**",
          },
        })
      end
    end,
  },
}
