local function hide_panel(win)
  vim.cmd.stopinsert()
  if #vim.api.nvim_tabpage_list_wins(0) > 1 then
    vim.api.nvim_win_hide(win)
  else
    vim.cmd.enew()
  end
end

local function terminal_is_running(buf)
  if type(buf) ~= "number" or not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "terminal" then
    return false
  end
  local channel = vim.bo[buf].channel
  return channel > 0 and vim.fn.jobwait({ channel }, 0)[1] == -1
end

local function current_file_folder(buf)
  local filename = vim.api.nvim_buf_get_name(buf)
  local folder = vim.bo[buf].buftype == "" and vim.fs.dirname(filename)
  folder = folder and vim.uv.fs_realpath(folder) or vim.fn.getcwd()
  return vim.fs.normalize(folder)
end

local function toggle_terminal()
  local panel
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local buf = vim.api.nvim_win_get_buf(win)
    if vim.b[buf].folder_terminal then
      if terminal_is_running(buf) then
        hide_panel(win)
        return
      end
      panel = win
      break
    end
  end

  local source = vim.api.nvim_get_current_buf()
  local folder = current_file_folder(source)
  local tab = vim.api.nvim_get_current_tabpage()
  local ok, terminal = pcall(vim.api.nvim_tabpage_get_var, tab, "folder_terminal_buf")
  if not ok or not terminal_is_running(terminal) or vim.b[terminal].folder_terminal_tab ~= tab then
    terminal = nil
  end

  local create_shell = terminal == nil
  terminal = terminal or vim.api.nvim_create_buf(false, false)

  vim.cmd.stopinsert()
  if panel then
    vim.api.nvim_set_current_win(panel)
    vim.api.nvim_win_set_buf(panel, terminal)
  else
    vim.api.nvim_open_win(terminal, true, { win = -1, split = "below", height = 12 })
  end

  -- Keep the editor's cwd unchanged; the terminal opens in the focused file's folder.
  vim.cmd.lcd(vim.fn.fnameescape(folder))
  if create_shell then
    vim.api.nvim_cmd({ cmd = "terminal", args = { "powershell.exe" } }, {})
    terminal = vim.api.nvim_get_current_buf()
    vim.b[terminal].folder_terminal = true
    vim.b[terminal].folder_terminal_tab = tab
    vim.bo[terminal].buflisted = false
    vim.api.nvim_tabpage_set_var(tab, "folder_terminal_buf", terminal)
  elseif vim.b[terminal].folder_terminal_dir ~= folder then
    local escaped_folder = folder:gsub("'", "''")
    vim.api.nvim_chan_send(vim.bo[terminal].channel, "Set-Location -LiteralPath '" .. escaped_folder .. "'\r\n")
  end
  vim.b[terminal].folder_terminal_dir = folder
  vim.cmd.startinsert()
end

-- <C-`> only arrives as itself with enhanced keyboard protocols (e.g. kitty).
-- In plain terminal encoding, Ctrl+` becomes NUL, which Neovim sees as <C-@>.
local terminal_opts = { desc = "Toggle terminal in file's folder" }
vim.keymap.set({ "n", "i", "t" }, "<C-`>", toggle_terminal, terminal_opts)
vim.keymap.set({ "n", "i", "t" }, "<C-@>", toggle_terminal, terminal_opts)
vim.keymap.set("n", "<leader>tt", toggle_terminal, terminal_opts)