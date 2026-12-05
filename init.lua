-- leader must be set before lazy.nvim loads plugins
vim.g.mapleader = " "
vim.g.maplocalleader = " "

require("mehrshad.core.options")
require("mehrshad.core.keymaps")
require("mehrshad.core.rtl") -- show Persian/Arabic text right-to-left
require("mehrshad.lazy")
require("mehrshad.core.persian")
