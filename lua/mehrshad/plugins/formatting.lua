-- Formatting (replaces neoformat + vim-autoformat).
-- Uses the project's local prettier if present, else Mason's.
-- Not on save: your project has no prettier config, so auto-format would churn diffs.
return {
  {
    "mason-org/mason.nvim",
    cmd = "Mason",
    opts = { ui = { border = "rounded" } },
  },

  {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "WhoIsSethDaniel/mason-tool-installer.nvim" },
    keys = {
      {
        "<leader>mp",
        function() require("conform").format({ lsp_format = "fallback", timeout_ms = 3000 }) end,
        mode = { "n", "v" },
        desc = "Format file / selection",
      },
    },
    opts = {
      formatters_by_ft = {
        typescript = { "prettier" },
        javascript = { "prettier" },
        typescriptreact = { "prettier" },
        javascriptreact = { "prettier" },
        html = { "prettier" },
        htmlangular = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        yaml = { "prettier" },
        markdown = { "prettier" },
        lua = { "stylua" },
      },
      -- To enable format-on-save later, uncomment:
      -- format_on_save = { timeout_ms = 1000, lsp_format = "fallback" },
    },
  },
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = {
        "prettier", "stylua",
        -- language servers used by lsp.lua (React / TypeScript)
        "vtsls", "eslint-lsp", "css-lsp", "emmet-language-server", "json-lsp",
      },
    },
  },
}
