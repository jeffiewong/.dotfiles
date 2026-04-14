return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          files = {
            hidden = true,
            ignored = false,
          },
          grep = {
            hidden = true,
            ignored = false,
          },
        },
        win = {
          input = {
            keys = {
              ["H"] = { "toggle_hidden", mode = "n" },
              ["I"] = { "toggle_ignored", mode = "n" },
            }
          }
        }
      },
    },
  },
}
