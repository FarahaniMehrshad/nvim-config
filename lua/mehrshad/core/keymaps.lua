local keymap = vim.keymap -- for conciseness

---------------------
-- General Keymaps
---------------------

-- DISABLED: an insert-mode "ll" mapping fires while typing words like
-- null, call, all, fill, will... Re-enable if you really want it.
-- keymap.set("i", "ll", "<C-o>")

-- use jj to exit insert mode
keymap.set("i", "jj", "<ESC>")

-- clear search highlights
keymap.set("n", "<leader>nh", ":nohl<CR>", { desc = "Clear search highlights" })

-- Toggle between the current and previously used buffer.
keymap.set('n', '<leader><leader>', '<C-^>', { desc = 'Switch to previous buffer' })

-- delete single character without copying into register
keymap.set("n", "x", '"_x')

-- Delete a visual selection without replacing the yank register.
keymap.set('x', 'D', '"_d', { desc = 'Delete selection without yanking' })

-- increment/decrement numbers
keymap.set("n", "<leader>+", "<C-a>", { desc = "Increment number" })
keymap.set("n", "<leader>-", "<C-x>", { desc = "Decrement number" })

keymap.set("n", "<leader>mm", function()
  require("mehrshad.core.line_marks").toggle()
end, { desc = "Toggle mark on current line" })

-- window management
keymap.set("n", "<leader>sv", "<C-w>v", { desc = "Split window vertically" })
keymap.set("n", "<leader>sh", "<C-w>s", { desc = "Split window horizontally" })
keymap.set("n", "<leader>se", "<C-w>=", { desc = "Make splits equal size" })
keymap.set("n", "<leader>sx", ":close<CR>", { desc = "Close current split" })

keymap.set("n", "<leader>to", ":tabnew<CR>", { desc = "Open new tab" })
keymap.set("n", "<leader>tx", ":tabclose<CR>", { desc = "Close current tab" })
keymap.set("n", "<leader>tn", ":tabn<CR>", { desc = "Next tab" })
keymap.set("n", "<leader>tp", ":tabp<CR>", { desc = "Previous tab" })

-- move between splits with Ctrl+hjkl
keymap.set("n", "<C-h>", "<C-w>h")
keymap.set("n", "<C-j>", "<C-w>j")
keymap.set("n", "<C-k>", "<C-w>k")
keymap.set("n", "<C-l>", "<C-w>l")

-- move selected lines up/down in visual mode
keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })

-- Neovim 0.11+ ships default LSP maps starting with "gr" (grn, grr, gra, gri, grt).
-- They clash with vim-ReplaceWithRegister's gr{motion}, so remove them;
for _, lhs in ipairs({ "grn", "grr", "gri", "grt" }) do
  pcall(vim.keymap.del, "n", lhs)
end
pcall(vim.keymap.del, { "n", "x" }, "gra")

-- :Cheatsheet — open CHEATSHEET.md in a centered floating window (q / Esc to close)
vim.api.nvim_create_user_command("Cheatsheet", function()
  local path = vim.fn.stdpath("config") .. "/CHEATSHEET.md"
  if vim.fn.filereadable(path) == 0 then
    vim.notify("Cheatsheet not found: " .. path, vim.log.levels.ERROR)
    return
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, vim.fn.readfile(path))
  vim.bo[buf].filetype = "markdown"
  vim.bo[buf].modifiable = false
  vim.bo[buf].bufhidden = "wipe"

  local width = math.min(110, math.floor(vim.o.columns * 0.85))
  local height = math.floor(vim.o.lines * 0.85)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = "rounded",
    title = " Cheat Sheet ",
    title_pos = "center",
  })
  vim.wo[win].wrap = false
  vim.wo[win].cursorline = true

  for _, key in ipairs({ "q", "<Esc>" }) do
    vim.keymap.set("n", key, "<cmd>close<CR>", { buffer = buf, nowait = true })
  end
end, { desc = "Show Neovim cheat sheet" })

keymap.set("n", "<leader>?", "<cmd>Cheatsheet<CR>", { desc = "Show cheat sheet" })

-- Plugin keymaps (telescope, nvim-tree, LSP, ...) live next to each plugin
-- in lua/mehrshad/plugins/*.lua. Press <space> and wait to see them all.
