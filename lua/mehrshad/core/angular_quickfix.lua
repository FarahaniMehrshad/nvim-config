local function project_root()
  local buf = vim.api.nvim_get_current_buf()
  local filename = vim.api.nvim_buf_get_name(buf)
  local start = vim.bo[buf].buftype == "" and vim.fs.dirname(filename) or vim.fn.getcwd()
  local marker = vim.fs.find("angular.json", { upward = true, path = start, limit = 1 })[1]
  return marker and vim.fs.dirname(marker) or nil
end

local function log_path(root)
  local normalized = vim.fs.normalize(root):gsub("\\", "/"):lower()
  local key = vim.fn.sha256(normalized)
  return vim.fs.joinpath(vim.fn.stdpath("data"), "angular-cli-logs", key .. ".log")
end

local function clean_line(line)
  return line:gsub("\27%[[%d;?]*[%a]", ""):gsub("\r", "")
end

local function resolve_path(path, root)
  path = vim.trim(path)
  if path:match("^%a:[/\\]") or path:match("^[/\\]") then
    return path
  end
  return vim.fs.joinpath(root, path)
end

local function show_error_dialog()
  local config = require("telescope.config").values
  local opts = {
    layout_strategy = "vertical",
    sorting_strategy = "ascending",
    default_selection_index = 1,
    layout_config = {
      width = 0.92,
      height = 0.9,
      prompt_position = "top",
      mirror = true,
      preview_height = 0.5,
      preview_cutoff = 20,
    },
    file_ignore_patterns = {},
  }
  local make_entry = require("telescope.make_entry").gen_from_quickfix(opts)
  require("telescope.pickers").new(opts, {
    prompt_title = "Angular CLI errors",
    finder = require("telescope.finders").new_table({
      results = vim.fn.getqflist(),
      entry_maker = function(item)
        local entry = make_entry(item)
        entry.display = function(result)
          return ("%s:%d:%d  %s"):format(vim.fs.basename(result.filename), result.lnum, result.col, result.text)
        end
        return entry
      end,
    }),
    sorter = config.generic_sorter(opts),
    previewer = require("telescope.previewers").new_buffer_previewer({
      title = "Error details",
      define_preview = function(self, entry)
        local lines = { ("%s:%d:%d"):format(entry.filename, entry.lnum, entry.col), "" }
        vim.list_extend(lines, vim.split(entry.text, "\n", { plain = true }))
        vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, lines)
        local win = vim.wo[self.state.winid]
        win.wrap = true
        win.linebreak = true
        vim.api.nvim_win_set_cursor(self.state.winid, { 1, 0 })
      end,
    }),
  }):find()
end

local function load_angular_errors()
  local root = project_root()
  if not root then
    vim.notify("No angular.json found above the current file", vim.log.levels.WARN)
    return
  end

  local log = log_path(root)
  if vim.fn.filereadable(log) == 0 then
    vim.notify("No Angular start log found. Run angular-start.ps1 from your external PowerShell terminal.", vim.log.levels.WARN)
    return
  end

  local lines = vim.fn.readfile(log)
  local items, seen, pending_error = {}, {}, nil
  local succeeded = false

  for _, raw in ipairs(lines) do
    local line = clean_line(raw)
    local status = vim.trim(line):gsub("^[^%w]+", "")
    if status:match("^Build at: %d%d%d%d%-")
      or status:match("^Application bundle generation failed%. %[[%d.]+ seconds%]")
    then
      -- Angular prints the build summary before the diagnostics for that build.
      items, seen, pending_error = {}, {}, nil
      succeeded = false
    elseif status == "Compiled successfully." or status == "Compiled with warnings."
      or status:match("^Application bundle generation complete%. %[[%d.]+ seconds%]")
    then
      items, seen, pending_error = {}, {}, nil
      succeeded = true
    end
    if line:find("%[ERROR%]") or line:match("error%s+[A-Z]+%d+") then
      pending_error = vim.trim(line)
    end

    -- Webpack prefixes the diagnostic location with "Error: ".
    local location = vim.trim(line):gsub("^Error:%s+", "")
    local file, lnum, col, message = location:match("^(.+%.[%w_%-]+):(%d+):(%d+):?%s*%-?%s*(.*)")
    if not file then
      file, lnum, col, message = location:match("^(.+%.[%w_%-]+)%((%d+),(%d+)%)%s*:%s*(.*)")
    end

    if file and (pending_error or (message and message:match("^error%s+[A-Z]+%d+"))) then
      local filename = resolve_path(file, root)
      local key = filename .. ":" .. lnum .. ":" .. col
      local stat = vim.uv.fs_stat(filename)
      if stat and stat.type == "file" and not seen[key] then
        seen[key] = true
        items[#items + 1] = {
          filename = filename,
          lnum = tonumber(lnum),
          col = tonumber(col),
          text = message and vim.trim(message) ~= "" and vim.trim(message) or pending_error or vim.trim(line),
        }
      end
      pending_error = nil
    end
  end

  if #items == 0 then
    if vim.fn.getqflist({ title = true }).title == "Angular CLI errors" then
      vim.fn.setqflist({}, "r", { title = "Angular CLI errors", items = {} })
      vim.cmd.cclose()
    end
    local message = succeeded and "Latest Angular build has no errors." or "No file/line errors found in the latest Angular build."
    vim.notify(message, vim.log.levels.INFO)
    return
  end

  vim.fn.setqflist({}, "r", { title = "Angular CLI errors", items = items })
  show_error_dialog()
  vim.notify(string.format("Loaded %d Angular error(s) into quickfix", #items), vim.log.levels.INFO)
end

vim.api.nvim_create_user_command("AngularQuickfix", load_angular_errors, {
  desc = "Load Angular CLI errors from the external start log into quickfix",
})

vim.keymap.set("n", "<leader>qe", load_angular_errors, {
  desc = "Load Angular CLI errors into quickfix",
})