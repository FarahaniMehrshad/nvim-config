-- General editing / UI plugins
return {
  -- your existing editing plugins
  "tpope/vim-surround", -- ys/cs/ds surroundings
  "inkarkat/vim-ReplaceWithRegister", -- gr{motion} replace with register
  -- (commenting with gc/gcc is now built into Neovim; Comment.nvim no longer needed)

  -- maximize/restore a split (<leader>sm)
  {
    "szw/vim-maximizer",
    keys = { { "<leader>sm", "<cmd>MaximizerToggle<CR>", desc = "Maximize/restore split" } },
  },

  -- file explorer
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    init = function()
      vim.g.loaded_netrw = 1
      vim.g.loaded_netrwPlugin = 1
    end,
    keys = {
      { "<leader>e", "<cmd>NvimTreeToggle<CR>", desc = "Toggle file explorer" },
      { "<leader>E", "<cmd>NvimTreeFindFile<CR>", desc = "Reveal current file in explorer" },
    },
    config = function()
      vim.cmd([[ highlight NvimTreeIndentMarker guifg=#3FC5FF ]])
      require("nvim-tree").setup({
        view = {
          width = function() return math.max(1, math.min(35, math.floor(vim.o.columns / 5))) end,
          preserve_window_proportions = true,
        },
        renderer = { indent_markers = { enable = true } },
        filters = { custom = { "^.git$" } },
        git = { ignore = false },
      })
      local tree = require("nvim-tree.api").tree
      local group = vim.api.nvim_create_augroup("MehrshadNvimTreeLayout", { clear = true })
      vim.api.nvim_create_autocmd({ "VimResized", "TabEnter" }, {
        group = group,
        callback = function()
          if tree.is_visible() then tree.resize() end
        end,
      })
    end,
  },

  -- fuzzy finder
  {
    "nvim-telescope/telescope.nvim",
    branch = "master",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-tree/nvim-web-devicons" },
    cmd = "Telescope",
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
      { "<leader>fs", "<cmd>Telescope live_grep<cr>", desc = "Find string (live grep)" },
      { "<leader>fc", "<cmd>Telescope grep_string<cr>", desc = "Find string under cursor" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Find buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Find help" },
      { "<leader>fr", "<cmd>Telescope oldfiles<cr>", desc = "Recent files" },
      { "<leader>gc", "<cmd>Telescope git_commits<cr>", desc = "Git commits" },
      { "<leader>gfc", "<cmd>Telescope git_bcommits<cr>", desc = "Git commits (file)" },
      { "<leader>gb", "<cmd>Telescope git_branches<cr>", desc = "Git branches" },
      { "<leader>gs", "<cmd>Telescope git_status<cr>", desc = "Git status" },
    },
    config = function()
      local actions = require("telescope.actions")
      require("telescope").setup({
        defaults = {
          path_display = { "smart" },
          file_ignore_patterns = { "node_modules", "%.git/", "dist/", "%.angular/" },
          mappings = {
            i = {
              ["<C-k>"] = actions.move_selection_previous,
              ["<C-j>"] = actions.move_selection_next,
            },
          },
        },
      })
    end,
  },

  -- shows available keybindings when you pause after <space>
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      spec = {
        { "<leader>f", group = "find" },
        { "<leader>g", group = "git" },
        { "<leader>w", group = "Git Workbench" },
        { "<leader>s", group = "split" },
        { "<leader>t", group = "tab" },
        { "<leader>c", group = "code" },
      },
    },
  },

  -- status line
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = { options = { theme = "auto", globalstatus = true } },
  },

  -- git signs in the gutter + hunk actions
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      on_attach = function(bufnr)
        local gs = require("gitsigns")
        local map = function(lhs, rhs, desc)
          vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
        end
        map("]h", function() gs.nav_hunk("next") end, "Next git hunk")
        map("[h", function() gs.nav_hunk("prev") end, "Prev git hunk")
        map("<leader>gp", gs.preview_hunk, "Preview hunk")
        map("<leader>gr", gs.reset_hunk, "Reset hunk")
        map("<leader>gB", gs.blame_line, "Blame line")
      end,
    },
  },

  -- auto-close brackets/quotes
  { "windwp/nvim-autopairs", event = "InsertEnter", opts = {} },

  -- auto-close/rename HTML tags (works in Angular templates)
  { "windwp/nvim-ts-autotag", event = { "BufReadPre", "BufNewFile" }, opts = {} },

  -- indentation guides
  { "lukas-reineke/indent-blankline.nvim", main = "ibl", event = { "BufReadPre", "BufNewFile" }, opts = {} },
}
