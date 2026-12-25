-- All additional debugging settings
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
      { "<S-F5>", function() require("dap").terminate() end, desc = "DAP Terminate" },
      { "<C-F5>", function() require("dap").restart() end, desc = "DAP restart" },
    },
    opts = function()
      -- Replaces the typescript extra's configurations
      for _, language in ipairs({ "typescript", "javascript", "typescriptreact", "javascriptreact" }) do
        require("dap").configurations[language] = {
          {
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
          },
          {
            -- Start local server with: NODE_OPTIONS='--inspect' npm run dev
            type = "pwa-node",
            request = "attach",
            name = "Next.js: Attach",
            cwd = "${workspaceFolder}",
            skipFiles = { "<node_internals>/**" },
            sourceMaps = true,
            autoAttachChildProcesses = true,
            resolveSourceMapLocations = {
              "${workspaceFolder}/**",
              "!**/node_modules/**",
            },
            port = 9230,
          },
        }
      end
    end,
  },
}
