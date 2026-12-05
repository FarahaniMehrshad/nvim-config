local opt = vim.opt

opt.relativenumber = true
opt.number = true

opt.tabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.autoindent = true

opt.wrap = false

opt.ignorecase = true
opt.smartcase = true

opt.cursorline = true

opt.termguicolors = true
opt.background = "dark"
opt.signcolumn = "yes"

opt.backspace = "indent,eol,start"

opt.clipboard:append("unnamedplus")

opt.splitright = true
opt.splitbelow = true

opt.iskeyword:append("-")

opt.updatetime = 250 -- faster CursorHold / diagnostics
opt.timeoutlen = 400 -- which-key popup delay
opt.undofile = true -- persistent undo across sessions
opt.scrolloff = 8
opt.mouse = "a"

-- machine-specific Python for :python3 plugins; only used if it exists on this machine
local python = "C:/Users/Mehrshad/AppData/Local/Programs/Python/Python312/python.exe"
if vim.uv.fs_stat(python) then vim.g.python3_host_prog = python end

-- Diagnostics (errors/warnings from LSP)
vim.diagnostic.config({
  virtual_text = { spacing = 2, prefix = "●" },
  severity_sort = true,
  float = { border = "rounded", source = true },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "E",
      [vim.diagnostic.severity.WARN] = "W",
      [vim.diagnostic.severity.HINT] = "H",
      [vim.diagnostic.severity.INFO] = "I",
    },
  },
})

-- briefly highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
  callback = function() vim.hl.on_yank() end,
})

-- Save modified files when leaving Insert mode, a buffer, or Neovim focus.
vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave", "FocusLost" }, {
  group = vim.api.nvim_create_augroup("AutoSave", { clear = true }),
  callback = function(event)
    local opts = vim.bo[event.buf]
    if opts.buftype == "" and opts.modified and not opts.readonly
      and vim.api.nvim_buf_get_name(event.buf) ~= "" then
      vim.api.nvim_buf_call(event.buf, function()
        vim.cmd("silent update")
      end)
    end
  end,
})
