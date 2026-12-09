local api = vim.api

local function is_tiled_window(win)
  local config = api.nvim_win_get_config(win)
  return config.relative == "" and not config.external
end

local function is_editor_window(win)
  local buf = api.nvim_win_get_buf(win)
  return vim.bo[buf].buftype == "" and not vim.b[buf].git_workbench
    and not vim.wo[win].previewwindow and not vim.wo[win].winfixbuf
end

local function remember_editor_window()
  local win = api.nvim_get_current_win()
  if is_tiled_window(win) and is_editor_window(win) then
    vim.t.last_editor_window = win
  end
end

local function workbench_session(win)
  if api.nvim_win_is_valid(win) then
    return vim.b[api.nvim_win_get_buf(win)].git_workbench
  end
end

local function telescope_selection_window(picker)
  local origin = picker.original_win_id
  if not workbench_session(origin) then
    return 0
  end

  local tab = api.nvim_win_get_tabpage(origin)
  local last_editor = vim.t[tab].last_editor_window
  local right_edge, sidebar_edge = 0, 0
  local editors = {}
  for _, win in ipairs(api.nvim_tabpage_list_wins(tab)) do
    if is_tiled_window(win) then
      local column = api.nvim_win_get_position(win)[2]
      local edge = column + api.nvim_win_get_width(win)
      right_edge = math.max(right_edge, edge)

      local buf = api.nvim_win_get_buf(win)
      if vim.bo[buf].filetype == "NvimTree" or vim.b[buf].git_workbench then
        sidebar_edge = math.max(sidebar_edge, edge)
      elseif is_editor_window(win) then
        editors[#editors + 1] = { win = win, column = column, edge = edge }
      end
    end
  end

  local destination
  for _, editor in ipairs(editors) do
    if editor.edge == right_edge and editor.column >= sidebar_edge then
      if editor.win == last_editor then
        return editor.win
      end
      destination = destination or editor.win
    end
  end
  if destination then
    return destination
  end

  local buf = api.nvim_create_buf(true, false)
  return api.nvim_open_win(buf, false, { split = "right", win = -1 })
end
local function guard_nvim_tree_watchers(tree)
  if vim.fn.has("win32") == 0 or not vim.version.lt(vim.uv.version_string(), "1.53.0") then
    return
  end

  -- Windows libuv before 1.53 can repeatedly report events after a watched folder is removed.
  local ok, watch = pcall(require, "nvim-tree.explorer.watch")
  if not ok or type(watch.create_watcher) ~= "function" then return end
  local create_watcher = watch.create_watcher
  local refresh_pending = false

  watch.create_watcher = function(node)
    local watcher = create_watcher(node)
    if not watcher or type(watcher.callback) ~= "function" then return watcher end

    local path = node.link_to or node.absolute_path
    local original = vim.uv.fs_stat(path)
    local on_event = watcher.callback
    watcher.callback = function(active)
      local current, _, code = vim.uv.fs_stat(path)
      local gone = code == "ENOENT" or code == "ENOTDIR"
      local replaced = current and (current.type ~= "directory"
        or original and (current.dev ~= original.dev or current.ino ~= original.ino))
      if not gone and not replaced then
        on_event(active)
        return
      end

      node:destroy_watcher()
      if current and current.type == "directory" then
        node.watcher = watch.create_watcher(node)
      end
      if refresh_pending then return end
      refresh_pending = true
      vim.schedule(function()
        refresh_pending = false
        tree.reload()
      end)
    end
    return watcher
  end
end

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
      guard_nvim_tree_watchers(tree)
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
    init = function()
      local group = api.nvim_create_augroup("MehrshadTelescopeEditorWindow", { clear = true })
      api.nvim_create_autocmd({ "WinEnter", "BufEnter" }, {
        group = group,
        callback = remember_editor_window,
      })
      remember_editor_window()
    end,
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
      { "<leader>fs", "<cmd>Telescope live_grep<cr>", desc = "Find string (live grep)" },
      {
        "<leader>fn",
        function()
          local matches = vim.fs.find("node_modules", {
            path = vim.fn.expand("%:p:h"), upward = true, type = "directory", limit = 1,
          })
          local node_modules = matches[1]
          if not node_modules then
            vim.notify("No node_modules directory found above this file", vim.log.levels.WARN)
            return
          end
          require("telescope.builtin").live_grep({
            search_dirs = { node_modules },
            additional_args = { "--hidden", "--no-ignore", "--follow" },
            file_ignore_patterns = {},
          })
        end,
        desc = "Search text in node_modules",
      },
      { "<leader>fc", "<cmd>Telescope grep_string<cr>", desc = "Find string under cursor" },
      { "<leader>fb", "<cmd>Telescope buffers<cr>", desc = "Find buffers" },
      { "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "Find help" },
      { "<leader>ml", function() require("mehrshad.core.line_marks").list() end, desc = "List marks in current file" },
      { "<leader>fr", "<cmd>Telescope oldfiles<cr>", desc = "Recent files" },
      { "<leader>gc", "<cmd>Telescope git_commits<cr>", desc = "Git commits" },
      { "<leader>gfc", "<cmd>Telescope git_bcommits<cr>", desc = "Git commits (file)" },
      { "<leader>gb", "<cmd>Telescope git_branches<cr>", desc = "Git branches" },
      { "<leader>gs", "<cmd>Telescope git_status<cr>", desc = "Git status" },
    },
    config = function()
      local actions = require("telescope.actions")
      local action_state = require("telescope.actions.state")
      require("telescope").setup({
        defaults = {
          get_selection_window = telescope_selection_window,
          path_display = { "smart" },
          file_ignore_patterns = { "node_modules", "%.git/", "dist/", "%.angular/" },
          mappings = {
            i = {
              ["<C-k>"] = actions.move_selection_previous,
              ["<C-j>"] = actions.move_selection_next,
            },
          },
        },
        pickers = {
          live_grep = {
            attach_mappings = function()
              local function correct_match_column(prompt_bufnr)
                local picker = action_state.get_current_picker(prompt_bufnr)
                local entry = action_state.get_selected_entry()
                if workbench_session(picker.original_win_id) and entry and entry.col then
                  -- Ripgrep reports one-based columns, but Telescope passes them to nvim_win_set_cursor.
                  entry.col = entry.col - 1
                end
              end

              for _, action in ipairs({
                actions.select_default, actions.select_horizontal, actions.select_vertical, actions.select_tab,
              }) do
                action:enhance({ pre = correct_match_column })
              end
              return true
            end,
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
      filter = function(mapping)
        local is_persian_alias = type(mapping.desc) == "string" and vim.startswith(mapping.desc, "Persian keyboard: ")
        return not (is_persian_alias and vim.startswith(mapping.lhs, vim.g.mapleader))
      end,
      spec = {
        { "<leader>a", group = "AI agents" },
        { "<leader>f", group = "find" },
        { "<leader>m", group = "marks" },
        { "<leader>g", group = "git" },
        { "<leader>w", group = "Git Workbench" },
        { "<leader>s", group = "split" },
        { "<leader>t", group = "tab" },
        { "<leader>c", group = "code" },
        { "<leader>r", group = "rename / restart LSP" },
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

  -- gc/gcc use {/* */} inside JSX and // elsewhere in .tsx files
  { "folke/ts-comments.nvim", event = "VeryLazy", opts = {} },

  -- show CSS colors (#ffb000, rgb(), hsl()) inline as a colored square
  {
    "brenoprata10/nvim-highlight-colors",
    event = { "BufReadPre", "BufNewFile" },
    opts = { render = "virtual", virtual_symbol = "■", enable_tailwind = false },
  },

  -- indentation guides
  { "lukas-reineke/indent-blankline.nvim", main = "ibl", event = { "BufReadPre", "BufNewFile" }, opts = {} },
}
