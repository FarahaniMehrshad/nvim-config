local group = vim.api.nvim_create_augroup("MehrshadFolderFiles", { clear = true })
local windows = vim.fn.has("win32") == 1

local function path_key(path)
  path = vim.fs.normalize(path)
  return windows and path:lower() or path
end

local directory = vim.fn.getcwd()
local args = vim.fn.argv()
local directory_arg = #args == 1 and vim.fn.isdirectory(args[1]) == 1
if directory_arg then
  directory = vim.fs.abspath(args[1])
end
directory = vim.uv.fs_realpath(directory) or directory

local folder_key = path_key(directory)
local store = vim.fs.joinpath(vim.fn.stdpath("state"), "folder-files")
local snapshot = vim.fs.joinpath(store, vim.fn.sha256(folder_key) .. ".json")

local function in_folder(file)
  return file ~= "" and vim.fs.relpath(folder_key, path_key(file)) ~= nil
end

vim.api.nvim_create_autocmd("VimEnter", {
  group = group,
  once = true,
  nested = true,
  callback = function()
    if (#args > 0 and not directory_arg) or vim.v.this_session ~= "" or vim.o.diff then
      return
    end

    local initial = vim.api.nvim_get_current_buf()
    local name = vim.api.nvim_buf_get_name(initial)
    local initial_path = name ~= "" and (vim.uv.fs_realpath(name) or name) or ""
    if vim.bo[initial].modified or (initial_path ~= "" and path_key(initial_path) ~= folder_key) then
      return
    end

    if directory_arg then vim.api.nvim_set_current_dir(directory) end
    if vim.fn.filereadable(snapshot) ~= 1 then return end
    local ok, files = pcall(vim.json.decode, table.concat(vim.fn.readfile(snapshot)))
    if not ok or not vim.islist(files) then return end

    local first
    for _, file in ipairs(files) do
      if type(file) == "string" and in_folder(file) and vim.fn.filereadable(file) == 1 then
        local buf = vim.fn.bufadd(file)
        vim.bo[buf].buflisted = true
        first = first or buf
      end
    end
    if first then
      vim.api.nvim_set_current_buf(first)
      if name ~= "" then vim.bo[initial].buflisted = false end
    end
  end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
  group = group,
  callback = function()
    if vim.v.dying ~= 0 or vim.o.diff or vim.v.this_session ~= "" then return end

    local current = vim.api.nvim_get_current_buf()
    local buffers = vim.fn.getbufinfo({ buflisted = 1 })
    table.sort(buffers, function(a, b)
      if a.bufnr == current then return b.bufnr ~= current end
      if b.bufnr == current then return false end
      return a.lastused > b.lastused
    end)

    local files = {}
    for _, buf in ipairs(buffers) do
      if vim.bo[buf.bufnr].buftype == "" and in_folder(buf.name) and vim.fn.filereadable(buf.name) == 1 then
        files[#files + 1] = buf.name
      end
    end
    if #files == 0 then return end

    local temp = snapshot .. "." .. vim.fn.getpid() .. ".tmp"
    local ok, err = pcall(function()
      vim.fn.mkdir(store, "p")
      if vim.fn.writefile({ vim.json.encode(files) }, temp) ~= 0 then
        error("could not write " .. temp)
      end
      local renamed, rename_error = vim.uv.fs_rename(temp, snapshot)
      if not renamed then error(rename_error) end
    end)
    if not ok then
      vim.uv.fs_unlink(temp)
      vim.notify("Could not save this folder's open files: " .. tostring(err), vim.log.levels.WARN)
    end
  end,
})
