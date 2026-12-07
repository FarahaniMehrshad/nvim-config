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

-- Neovim uses the Replace cursor shape when a floating window covers the editing cursor.
opt.guicursor:append("n-o-r:block-blinkon0")
local cursor_group = vim.api.nvim_create_augroup("MehrshadCursorShape", { clear = true })
vim.api.nvim_create_autocmd("ModeChanged", {
  group = cursor_group,
  pattern = { "*:R*", "R*:*" },
  callback = function()
    if vim.v.event.new_mode:sub(1, 1) == "R" then
      opt.guicursor:append("r:hor20")
    else
      opt.guicursor:remove("r:hor20")
    end
  end,
})
vim.api.nvim_create_autocmd({ "FocusGained", "VimResume" }, {
  group = cursor_group,
  callback = function()
    -- Re-send the current cursor styles when the terminal gets focus again.
    vim.o.guicursor = vim.o.guicursor
  end,
})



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

-- Allow a separate Python environment for Neovim providers.
local python = vim.env.NVIM_PYTHON3_HOST_PROG
if python and python ~= "" then vim.g.python3_host_prog = python end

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

-- Restore the last cursor position saved in ShaDa when a file is reopened.
vim.api.nvim_create_autocmd("BufWinEnter", {
  group = vim.api.nvim_create_augroup("RestoreFileCursor", { clear = true }),
  callback = function(event)
    local buf = event.buf
    if vim.bo[buf].buftype ~= "" or vim.api.nvim_buf_get_name(buf) == ""
      or vim.b[buf].file_cursor_restored
    then
      return
    end

    vim.b[buf].file_cursor_restored = true
    if vim.tbl_contains({ "gitcommit", "gitrebase" }, vim.bo[buf].filetype) then return end

    local cursor = vim.api.nvim_win_get_cursor(0)
    local saved = vim.api.nvim_buf_get_mark(buf, '"')
    if cursor[1] == 1 and cursor[2] == 0 and saved[1] > 0 and saved[1] <= vim.api.nvim_buf_line_count(buf) then
      vim.api.nvim_win_set_cursor(0, saved)
    end
  end,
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
