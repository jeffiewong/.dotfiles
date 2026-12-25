return {
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      transparent_background = true,
      integrations = {
        snacks = {
          enabled = true,
          indent_scope_color = "lavender",
        },
      },
      custom_highlights = function(colors)
        return {
          DapBreakpointRejected = { fg = colors.red },
          DapStopped = { fg = colors.yellow },
          DapStoppedLine = { bg = require("catppuccin.utils.colors").darken(colors.yellow, 0.2, colors.base) },
        }
      end,
    },
  },
}
