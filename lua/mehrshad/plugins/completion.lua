-- Completion popup (snippets, paths, and words from open buffers)
return {
  "saghen/blink.cmp",
  version = "1.*", -- release tag => downloads prebuilt fuzzy-matcher binary
  event = { "InsertEnter", "CmdlineEnter" },
  dependencies = { "rafamadriz/friendly-snippets" }, -- TS/HTML/React snippets (rafce, useState...)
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
      menu = {
        border = "rounded",
        -- Show "./components/Mark/Mark" next to auto-import items
        draw = {
          columns = { { "kind_icon" }, { "label", "label_description", gap = 1 } },
        },
      },
      ghost_text = { enabled = true },
    },
    sources = { default = { "lsp", "path", "snippets", "buffer" } },
    fuzzy = {
      implementation = "prefer_rust_with_warning",
      sorts = {
        -- Prefer Mark (component) over mark (HTML) when the typed case matches
        "exact",
        -- Emmet expansions should not beat TS/React component imports
        function(a, b)
          local function is_emmet(item)
            return item.client_name == "emmet_language_server"
              or item.client_name == "emmet_ls"
          end
          if is_emmet(a) == is_emmet(b) then return end
          return is_emmet(b)
        end,
        -- Prefer items that come from a module path (auto-imports)
        function(a, b)
          local function is_auto_import(item)
            local desc = item.labelDetails and item.labelDetails.description
            return type(desc) == "string" and desc:find("[./]") ~= nil
          end
          if is_auto_import(a) == is_auto_import(b) then return end
          return is_auto_import(a)
        end,
        "score",
        "sort_text",
      },
    },
  },
}
