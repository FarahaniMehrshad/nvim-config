local development_dir = vim.env.NVIM_GIT_WORKBENCH_DEV
local use_development = development_dir and development_dir ~= ""
  and vim.uv.fs_stat(vim.fs.joinpath(development_dir, "lua", "git_workbench", "init.lua"))

return {
  not use_development and "FarahaniMehrshad/git-workbench.nvim" or nil,
  name = "git-workbench.nvim",
  dir = use_development and development_dir or nil,
  commit = "a5798752227fe1738edc6466a1220e3aac161818",
  cmd = "GitWorkbench",
  keys = {
    { "<leader>ww", "<cmd>GitWorkbench<CR>", desc = "Open Changes panel" },
    { "<leader>wa", "<cmd>GitWorkbench actions<CR>", desc = "All Git Workbench actions" },
    { "<F8>", "<cmd>GitWorkbench actions<CR>", desc = "Git Workbench actions" },
    { "<leader>wb", "<cmd>GitWorkbench branches<CR>", desc = "Branches and tags" },
    { "<leader>wc", "<cmd>GitWorkbench commit<CR>", desc = "Commit selected changes" },
    { "<leader>wl", "<cmd>GitWorkbench log<CR>", desc = "Commit log" },
    { "<leader>wp", "<cmd>GitWorkbench push<CR>", desc = "Push preview" },
    { "<leader>wr", "<cmd>GitWorkbench recent-branches<CR>", desc = "Recently created local branches" },
    { "<leader>ws", "<cmd>GitWorkbench stash<CR>", desc = "Stash menu" },
  },
  main = "git_workbench",
  opts = {
    gutter = false,
    push_hooks = false,
    width = function() return math.max(1, math.min(38, math.floor(vim.o.columns / 5))) end,
  },
}
