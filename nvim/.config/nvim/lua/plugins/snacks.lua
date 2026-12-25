return {
  {
    "folke/snacks.nvim",
    opts = {
      picker = {
        sources = {
          files = {
            hidden = true,
          },
          grep = {
            hidden = true,
          },
        },
        win = {
          input = {
            keys = {
              ["H"] = { "toggle_hidden", mode = "n" },
              ["I"] = { "toggle_ignored", mode = "n" },
            },
          },
        },
      },
    },
  },
}
