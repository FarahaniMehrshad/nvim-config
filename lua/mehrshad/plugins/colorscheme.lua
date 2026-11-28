return {
  "scottmckendry/cyberdream.nvim",
  lazy = false,
  priority = 1000,
  config = function()
    require("cyberdream").setup({
      transparent = true,
      italic_comments = true,
      hide_fillchars = true,
      borderless_pickers = true,
      highlights = {
        Comment = { fg = "#696969", bg = "NONE", italic = true },
      },
      colors = {
        bg = "#000000",
        green = "#00ff00",
        magenta = "#ff00ff",
      },
    })
    vim.cmd.colorscheme("cyberdream")
  end,
}
