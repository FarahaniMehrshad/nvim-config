local api = vim.api
local namespace = api.nvim_create_namespace("MehrshadFileTabs")
local pending = false
local targets = {}

local function file_buffers()
  local files = {}
  for _, buf in ipairs(api.nvim_list_bufs()) do
    local opts = vim.bo[buf]
    if opts.buflisted and opts.buftype == "" and api.nvim_buf_get_name(buf) ~= "" then
      files[#files + 1] = buf
    end
  end
  table.sort(files)
  return files
end

local function is_editor(win)
  return api.nvim_win_get_config(win).relative == "" and not vim.wo[win].winfixbuf
    and vim.bo[api.nvim_win_get_buf(win)].buftype == ""
end

local function render()
  local win = vim.t.file_tab_window
  local current = api.nvim_get_current_win()
  if is_editor(current) then vim.t.file_tab_editor = current end
  local editor = vim.t.file_tab_editor
  if not editor or not api.nvim_win_is_valid(editor) or not is_editor(editor) then
    editor = vim.iter(api.nvim_tabpage_list_wins(0)):find(is_editor)
    vim.t.file_tab_editor = editor
  end
  local files = file_buffers()
  if #files == 0 or not editor then
    if win and api.nvim_win_is_valid(win) then
      local tiled = vim.iter(api.nvim_tabpage_list_wins(0)):filter(function(other)
        return api.nvim_win_get_config(other).relative == ""
      end):totable()
      if #tiled == 1 then
        api.nvim_open_win(api.nvim_create_buf(true, false), true, { win = -1, split = "below" })
      end
      api.nvim_win_close(win, true)
    end
    return
  end

  if not win or not api.nvim_win_is_valid(win) then
    local buf = api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = "wipe"
    local ok
    ok, win = pcall(api.nvim_open_win, buf, false, {
      win = -1, split = "above", height = 1, focusable = false, mouse = true, style = "minimal",
    })
    if not ok then
      api.nvim_buf_delete(buf, { force = true })
      return
    end
    vim.t.file_tab_window = win
    local wo = vim.wo[win]
    wo.winfixheight = true
    wo.winfixbuf = true
    wo.wrap = true
    wo.linebreak = false
    wo.scrolloff = 0
    wo.list = false
    wo.showbreak = ""
    wo.winhighlight = "Normal:TabLineFill,NormalNC:TabLineFill"
  end

  local buf = api.nvim_win_get_buf(win)
  local width = api.nvim_win_get_width(win)
  local active = api.nvim_win_get_buf(editor)
  local rows, entries = { "" }, {}
  local row_width, active_row = 0, 1
  for _, file in ipairs(files) do
    local name = vim.fn.strtrans(vim.fs.basename(api.nvim_buf_get_name(file)))
    local text = " " .. name .. (vim.bo[file].modified and " ● " or " ")
    local label = text .. "× │"
    local cells = vim.fn.strdisplaywidth(label)
    local row = #rows
    if row_width > 0 and row_width + cells > width then
      rows[row + 1] = ""
      row, row_width = row + 1, 0
    end
    local first = #rows[row]
    rows[row] = rows[row] .. label
    entries[#entries + 1] = { file = file, row = row, first = first, last = #rows[row], close = first + #text }
    row_width = row_width + cells
    if file == active then active_row = row end
  end

  api.nvim_buf_set_lines(buf, 0, -1, false, rows)
  api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  for _, entry in ipairs(entries) do
    api.nvim_buf_set_extmark(buf, namespace, entry.row - 1, entry.first, {
      end_col = entry.last, hl_group = entry.file == active and "TabLineSel" or "TabLine",
    })
  end
  targets = entries
  local height = api.nvim_win_text_height(win, {}).all
  local limit = math.max(1, math.floor(vim.o.lines / 2))
  height = math.min(height, limit)
  if api.nvim_win_get_height(win) ~= height then api.nvim_win_set_height(win, height) end
  if api.nvim_win_get_cursor(win)[1] ~= active_row then api.nvim_win_set_cursor(win, { active_row, 0 }) end
end

local function refresh()
  if pending then return end
  pending = true
  vim.schedule(function()
    pending = false
    render()
  end)
end

local function close_current_file()
  local win = api.nvim_get_current_win()
  if not is_editor(win) then return end
  local buf = api.nvim_get_current_buf()
  local files = file_buffers()
  local index = vim.fn.index(files, buf) + 1
  if index == 0 then return end
  if vim.bo[buf].modified then
    vim.notify("Save your changes before closing this file.", vim.log.levels.WARN)
    return
  end

  local replacement = files[index + 1] or files[index - 1] or api.nvim_create_buf(true, false)
  for _, window in ipairs(vim.fn.win_findbuf(buf)) do
    api.nvim_win_set_buf(window, replacement)
  end
  vim.cmd.bdelete(buf)
end

vim.keymap.set("n", "qq", close_current_file, { desc = "Close current file tab" })

local function cycle(step, key)
  if vim.bo.buftype ~= "" or vim.wo.winfixbuf then return key end
  local files = file_buffers()
  if #files == 0 then return key end
  local index = vim.fn.index(files, api.nvim_get_current_buf())
  if index == -1 then index = step == 1 and -1 or 0 end
  local file = files[(index + step) % #files + 1]
  return ("<Cmd>buffer %d<CR>"):format(file)
end

local group = api.nvim_create_augroup("MehrshadFileTabs", { clear = true })
api.nvim_create_autocmd({
  "VimEnter", "BufAdd", "BufDelete", "BufFilePost", "BufModifiedSet",
  "BufEnter", "WinEnter", "WinClosed", "WinResized", "VimResized", "TabEnter",
}, { group = group, callback = refresh })

api.nvim_create_autocmd("WinEnter", {
  group = group,
  callback = function()
    local editor = vim.t.file_tab_editor
    if api.nvim_get_current_win() == vim.t.file_tab_window and editor and api.nvim_win_is_valid(editor) then
      api.nvim_set_current_win(editor)
    end
  end,
})

api.nvim_create_autocmd("QuitPre", {
  group = group,
  callback = function()
    local win = vim.t.file_tab_window
    if win and api.nvim_win_is_valid(win) and #api.nvim_tabpage_list_wins(0) == 2 then
      api.nvim_win_close(win, true)
    end
  end,
})

vim.keymap.set("n", "<PageUp>", function() return cycle(-1, "<PageUp>") end,
  { expr = true, desc = "Previous file tab" })
vim.keymap.set("n", "<PageDown>", function() return cycle(1, "<PageDown>") end,
  { expr = true, desc = "Next file tab" })
vim.keymap.set("n", "<LeftMouse>", function()
  local mouse = vim.fn.getmousepos()
  if mouse.winid ~= vim.t.file_tab_window then return "<LeftMouse>" end
  for _, entry in ipairs(targets) do
    if entry.row == mouse.line and entry.first < mouse.column and mouse.column <= entry.last then
      if mouse.column > entry.close then
        return ("<Cmd>bdelete %d<CR>"):format(entry.file)
      end
      vim.schedule(function()
        local editor = vim.t.file_tab_editor
        if editor and api.nvim_win_is_valid(editor) and api.nvim_buf_is_valid(entry.file) then
          api.nvim_win_call(editor, function() vim.cmd.buffer(entry.file) end)
          api.nvim_set_current_win(editor)
        end
      end)
      break
    end
  end
  return "<Ignore>"
end, { expr = true, desc = "Select file tab" })

refresh()
