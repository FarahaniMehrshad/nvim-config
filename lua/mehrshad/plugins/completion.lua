-- Autocompletion popup (IDE-style suggestions from LSP, snippets, paths, buffer words)
return {
  "saghen/blink.cmp",
  version = "1.*", -- release tag => downloads prebuilt fuzzy-matcher binary
  event = { "InsertEnter", "CmdlineEnter" },
  dependencies = { "rafamadriz/friendly-snippets" }, -- Angular/TS/HTML snippets
  opts = {
    -- <C-space> open menu, <C-n>/<C-p> or Up/Down navigate, <C-y> accept, <C-e> close
    -- Tab/S-Tab also navigate and jump through snippet placeholders
    keymap = {
      preset = "default",
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
    },
    completion = {
      list = { selection = { preselect = true, auto_insert = false } },
      documentation = { auto_show = true, auto_show_delay_ms = 200, window = { border = "rounded" } },
      menu = { border = "rounded" },
      ghost_text = { enabled = true },
    },
    signature = { enabled = true, window = { border = "rounded" } },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
    fuzzy = { implementation = "prefer_rust_with_warning" },
  },
}
