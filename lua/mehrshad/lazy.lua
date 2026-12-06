-- Bootstrap the plugin manager at the revision recorded in lazy-lock.json.
local lazypath = vim.fs.joinpath(vim.fn.stdpath("data"), "lazy", "lazy.nvim")
local entry = vim.fs.joinpath(lazypath, "lua", "lazy", "init.lua")
if not vim.uv.fs_stat(entry) then
  local lockfile = vim.fs.joinpath(vim.fn.stdpath("config"), "lazy-lock.json")
  local lock = vim.json.decode(table.concat(vim.fn.readfile(lockfile)))
  local pin = lock["lazy.nvim"]

  local function git(args)
    local output = vim.fn.system(args)
    if vim.v.shell_error == 0 then return true end
    vim.api.nvim_echo({ { "Failed to install lazy.nvim:\n" .. output, "ErrorMsg" } }, true, {})
    return false
  end

  if not vim.uv.fs_stat(vim.fs.joinpath(lazypath, ".git")) then
    if not git({
      "git", "clone", "--filter=blob:none", "--no-checkout", "--branch", pin.branch,
      "https://github.com/folke/lazy.nvim.git", lazypath,
    }) then return end
  end
  if not git({ "git", "-C", lazypath, "checkout", "--detach", pin.commit }) then return end
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  spec = { { import = "mehrshad.plugins" } },
  install = { colorscheme = { "cyberdream" } },
  checker = { enabled = true, notify = false }, -- check for plugin updates in the background
  change_detection = { notify = false },
})
