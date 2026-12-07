local api = vim.api
local M = {}

local function file_buffer()
  local buf = api.nvim_get_current_buf()
  if vim.bo[buf].buftype ~= "" or api.nvim_buf_get_name(buf) == "" then
    vim.notify("Open a file to use line marks.", vim.log.levels.WARN)
    return
  end
  return buf
end

local function line_marks(buf)
  return vim.tbl_filter(function(mark)
    return mark.mark:match("^'[a-z]$")
  end, vim.fn.getmarklist(buf))
end

function M.toggle()
  local buf = file_buffer()
  if not buf then return end

  local row, col = unpack(api.nvim_win_get_cursor(0))
  local used = {}
  for _, mark in ipairs(line_marks(buf)) do
    local name = mark.mark:sub(2)
    if mark.pos[2] == row then
      api.nvim_buf_del_mark(buf, name)
      vim.notify(("Removed mark %s from line %d."):format(name, row))
      return
    end
    used[name] = true
  end

  for code = string.byte("a"), string.byte("z") do
    local name = string.char(code)
    if not used[name] then
      api.nvim_buf_set_mark(buf, name, row, col, {})
      vim.notify(("Set mark %s on line %d."):format(name, row))
      return
    end
  end
  vim.notify("All 26 marks are in use for this file.", vim.log.levels.WARN)
end

function M.list()
  local buf = file_buffer()
  if not buf then return end
  if #line_marks(buf) == 0 then
    vim.notify("No line marks in this file.")
    return
  end

  local opts = { bufnr = buf, mark_type = "local", prompt_title = "Marks in current file" }
  local make_entry = require("telescope.make_entry").gen_from_marks(opts)
  opts.entry_maker = function(item)
    if not item.line:match("^[a-z] ") then return end
    local entry = make_entry(item)
    entry.bufnr = buf
    entry.col = item.col - 1
    return entry
  end
  require("telescope.builtin").marks(opts)
end

return M
