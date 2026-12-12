-- leader must be set before lazy.nvim loads plugins
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Read-only Git jobs can be cancelled by pickers, so skip optional index locks.
vim.env.GIT_OPTIONAL_LOCKS = "0"

require("mehrshad.core.options")
require("mehrshad.core.keymaps")
require("mehrshad.core.file_tabs")
require("mehrshad.core.angular_quickfix")
require("mehrshad.core.terminal")
require("mehrshad.core.window_layout")
require("mehrshad.core.rtl") -- show Persian/Arabic text right-to-left
require("mehrshad.lazy")
require("mehrshad.core.persian")
require("mehrshad.core.windows_keyboard")
require("mehrshad.core.folder_files")
