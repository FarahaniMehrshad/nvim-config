-- Language servers: Angular, TypeScript, HTML, CSS/SCSS, ESLint, JSON, Lua, Emmet.
-- Servers are installed by Mason into nvim-data/mason (see :Mason).
local servers = {
  "angularls@18.2.0", -- Angular templates + components; keep the major in sync with the project's Angular (see below)
  "ts_ls", -- TypeScript / JavaScript
  "html",
  "cssls", -- CSS / SCSS / Less
  "eslint", -- lint diagnostics + fixes from the project's .eslintrc
  "jsonls",
  "lua_ls", -- for editing this nvim config
  "emmet_language_server", -- div.foo>span*3 expansions in HTML/templates
}

return {
  {
    "mason-org/mason.nvim",
    cmd = "Mason",
    opts = { ui = { border = "rounded" } },
  },

  {
    "mason-org/mason-lspconfig.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig", -- provides default configs for each server
      "saghen/blink.cmp",
    },
    init = function()
      -- Warm up angularls when nvim starts inside an Angular project. ngserver can't
      -- cache its analysis (~9s cold on a large project), so start it right away by
      -- loading one component into a hidden, unlisted buffer. It analyzes in the
      -- background while you look for the file you actually want.
      vim.api.nvim_create_autocmd("VimEnter", {
        group = vim.api.nvim_create_augroup("UserAngularWarmup", { clear = true }),
        once = true,
        callback = function()
          vim.defer_fn(function()
            if #vim.lsp.get_clients({ name = "angularls" }) > 0 then return end -- already running

            local marker = vim.fs.find("angular.json", { upward = true, path = vim.fn.getcwd() })[1]
            if not marker then return end
            local root = vim.fs.dirname(marker)

            local file = vim.fs.joinpath(root, "src/app/app.component.ts")
            if not vim.uv.fs_stat(file) then
              file = vim.fs.find(function(name) return name:match("%.component%.ts$") end, {
                path = vim.fs.joinpath(root, "src"), type = "file", limit = 1,
              })[1]
            end
            if not file then return end

            local buf = vim.fn.bufadd(file)
            vim.bo[buf].buflisted = false
            vim.fn.bufload(buf) -- fires BufReadPre (loads LSP plugins) + filetype detection
            vim.schedule(function()
              if vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].filetype == "" then
                vim.bo[buf].filetype = "typescript"
              end
            end)
          end, 100)
        end,
      })
    end,
    config = function()
      require("mason").setup()

      -- advertise completion capabilities to every server
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("lua_ls", {
        settings = { Lua = { diagnostics = { globals = { "vim" } } } },
      })

      -- Angular: go-to-definition / hover / references inside templates.
      -- * Mason's angular-language-server is pinned to 18.2.0 to match the project's
      --   @angular/language-service 18.x. Newer servers (e.g. 22.x) crash on load with
      --   "ensureProjectAnalyzed is not a function". Don't update it in :Mason until the
      --   project is on a newer Angular; then bump "angularls@..." in `servers` above and run
      --   :MasonInstall angular-language-server@<matching version>
      -- * --forceStrictTemplates (editor only, doesn't affect builds): the project has
      --   strictTemplates=false, which skips type-checking inside *ngIf / ng-template
      --   bodies, so "go to" found nothing in most of each template.
      vim.lsp.config("angularls", {
        cmd = function(dispatchers, config)
          local root = (config and config.root_dir) or vim.fn.getcwd()
          local probe = table.concat({
            vim.fs.joinpath(root, "node_modules"), -- the project's typescript + @angular/language-service
            vim.fs.joinpath(vim.fn.stdpath("data"), "mason/packages/angular-language-server/node_modules"),
          }, ",")

          local core_version = ""
          local ok, pkg = pcall(function()
            return vim.json.decode(table.concat(vim.fn.readfile(vim.fs.joinpath(root, "package.json")), "\n"))
          end)
          if ok and type(pkg) == "table" then
            local v = (pkg.dependencies or {})["@angular/core"] or (pkg.devDependencies or {})["@angular/core"] or ""
            core_version = v:match("%d+%.%d+%.%d+") or ""
          end

          return vim.lsp.rpc.start({
            "ngserver", "--stdio",
            "--tsProbeLocations", probe,
            "--ngProbeLocations", probe,
            "--angularCoreVersion", core_version,
            "--forceStrictTemplates",
          }, dispatchers)
        end,
      })

      -- also attach Emmet in Angular templates
      vim.lsp.config("emmet_language_server", {
        filetypes = { "html", "htmlangular", "css", "scss", "less", "typescriptreact", "javascriptreact" },
      })

      require("mason-lspconfig").setup({
        ensure_installed = servers,
        -- calls vim.lsp.enable() for installed servers.
        -- eslint is excluded because the main project's eslint 7 can't load @angular-eslint 18
        -- (fails on the CLI too). Remove the exclude once the project is on eslint >= 8.
        automatic_enable = { exclude = { "eslint" } },
      })

      -- Buffer-local keymaps once a server attaches
      vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup("UserLspKeymaps", { clear = true }),
        callback = function(ev)
          local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
          end
          local tb = function(name) return "<cmd>Telescope " .. name .. "<CR>" end

          map("n", "gd", tb("lsp_definitions"), "Go to definition")
          map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
          map("n", "gR", tb("lsp_references"), "Show references")
          map("n", "gi", tb("lsp_implementations"), "Go to implementation")
          map("n", "gt", tb("lsp_type_definitions"), "Go to type definition")
          map("n", "K", function() vim.lsp.buf.hover({ border = "rounded" }) end, "Hover docs")
          map("i", "<C-s>", function() vim.lsp.buf.signature_help({ border = "rounded" }) end, "Signature help")
          map({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code actions / quick fix")
          map("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
          map("n", "<leader>D", tb("diagnostics bufnr=0"), "Buffer diagnostics")
          map("n", "<leader>d", vim.diagnostic.open_float, "Line diagnostics")
          map("n", "[d", function() vim.diagnostic.jump({ count = -1, float = true }) end, "Prev diagnostic")
          map("n", "]d", function() vim.diagnostic.jump({ count = 1, float = true }) end, "Next diagnostic")
          map("n", "<leader>rs", "<cmd>LspRestart<CR>", "Restart LSP")
          map("n", "<leader>ci", function()
            vim.lsp.buf.code_action({ context = { only = { "source.organizeImports" } }, apply = true })
          end, "Organize imports")
        end,
      })
    end,
  },
}
