-- Language servers for React + TypeScript work (Vite projects).
-- Every server skips projects that contain angular.json, so Angular work stays LSP-free.
-- Mason installs the server binaries (see the list in formatting.lua, or run :Mason);
-- tsc and oxlint run from the project's own node_modules instead.
local servers = {
  "tsc", -- TypeScript 7+ projects: the project's native `tsc --lsp` (current Vite template)
  "vtsls", -- TypeScript 6 and older (or before `npm install`): TS / JS / JSX / TSX
  "oxlint", -- lint rules from .oxlintrc.json (current Vite template)
  "eslint", -- lint rules from eslint.config.js (older templates, most tutorials)
  "cssls", -- CSS
  "emmet_language_server", -- div.card>h2+p expansions in JSX, HTML and CSS
  "jsonls", -- package.json / tsconfig.json with schema hover docs
}

-- Major version of the TypeScript package installed for this buffer's project, if any.
local function project_ts_major(bufnr)
  local file = vim.api.nvim_buf_get_name(bufnr)
  for dir in vim.fs.parents(file) do
    local pkg = vim.fs.joinpath(dir, "node_modules", "typescript", "package.json")
    if vim.uv.fs_stat(pkg) then
      local ok, data = pcall(vim.json.decode, table.concat(vim.fn.readfile(pkg), "\n"))
      local version = ok and type(data) == "table" and vim.version.parse(data.version or "")
      return version and version.major or nil
    end
  end
end

-- Extra per-server conditions on top of the Angular check.
local only_if = {
  tsc = function(bufnr) return (project_ts_major(bufnr) or 0) >= 7 end,
  vtsls = function(bufnr) return (project_ts_major(bufnr) or 0) < 7 end,
}

-- lspconfig's own tsc root check runs node_modules/.bin/tsc without its .cmd extension,
-- which fails on Windows; find the project root from lockfiles instead.
local root_override = {
  tsc = { { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lock", "bun.lockb" }, { ".git" } },
}

-- Full path (with .cmd on Windows) of a project-local binary, or nil.
local function local_bin(root, name)
  if not root then return nil end
  local path = vim.fs.joinpath(root, "node_modules", ".bin", name)
  if vim.fn.has("win32") == 1 then path = path .. ".cmd" end
  return vim.uv.fs_stat(path) and path or nil
end

-- Wrap a server's own root detection so it never starts inside an Angular project.
local function skip_angular(name)
  local default = vim.lsp.config[name] or {}
  local root_dir, markers = default.root_dir, default.root_markers
  if root_override[name] then root_dir, markers = nil, root_override[name] end
  vim.lsp.config(name, {
    root_dir = function(bufnr, start)
      if vim.fs.root(bufnr, "angular.json") then return end
      if only_if[name] and not only_if[name](bufnr) then return end
      -- tsc also attaches to *.module.css; skip plain CSS buffers
      if name == "tsc" then
        local ft = vim.bo[bufnr].filetype
        local file = vim.api.nvim_buf_get_name(bufnr)
        if ft == "css" and not file:match("%.module%.css$") then return end
      end
      -- some lspconfig root checks report "no project" as nil; don't start a rootless server then
      local function on_dir(dir) if dir then start(dir) end end
      if type(root_dir) == "function" then return root_dir(bufnr, on_dir) end
      if type(root_dir) == "string" then return on_dir(root_dir) end
      local root = (markers and vim.fs.root(bufnr, markers)) or vim.fs.root(bufnr, { "package.json", ".git" })
      on_dir(root or vim.fs.dirname(vim.api.nvim_buf_get_name(bufnr)))
    end,
  })
end

return {
  {
    "neovim/nvim-lspconfig", -- provides the default config for each server
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "mason-org/mason.nvim", -- puts Mason's binaries on PATH
      "saghen/blink.cmp",
      "b0o/SchemaStore.nvim",
    },
    config = function()
      vim.lsp.config("*", {
        capabilities = require("blink.cmp").get_lsp_capabilities(),
      })

      vim.lsp.config("vtsls", {
        settings = {
          vtsls = { autoUseWorkspaceTsdk = true }, -- use the project's TypeScript version
          typescript = {
            updateImportsOnFileMove = { enabled = "always" },
            preferences = { importModuleSpecifier = "relative" },
            inlayHints = {
              parameterNames = { enabled = "literals" },
              functionLikeReturnTypes = { enabled = true },
            },
          },
          javascript = { updateImportsOnFileMove = { enabled = "always" } },
        },
      })

      -- Start the project's own binaries by their real (.cmd) path.
      -- Attach to CSS so *.module.css class types refresh in components (see skip_angular).
      -- `tsc --lsp` uses pull diagnostics only (no push). Keep debounce short so Neovim
      -- re-requests textDocument/diagnostic soon after each edit.
      vim.lsp.config("tsc", {
        flags = { debounce_text_changes = 100 },
        cmd = function(dispatchers, config)
          local bin = local_bin(config.root_dir, "tsc") or "tsc"
          return vim.lsp.rpc.start({ bin, "--lsp", "--stdio" }, dispatchers)
        end,
        filetypes = {
          "javascript",
          "javascriptreact",
          "typescript",
          "typescriptreact",
          "css",
        },
        settings = {
          ["js/ts"] = {
            preferences = {
              includeCompletionsForModuleExports = true,
              includeCompletionsWithSnippetText = true,
              importModuleSpecifier = "relative",
              jsxAttributeCompletionStyle = "auto",
            },
          },
        },
      })
      vim.lsp.config("oxlint", {
        cmd = function(dispatchers, config)
          local bin = local_bin(config.root_dir, "oxlint") or "oxlint"
          return vim.lsp.rpc.start({ bin, "--lsp" }, dispatchers)
        end,
      })

      vim.lsp.config("jsonls", {
        settings = {
          json = {
            schemas = require("schemastore").json.schemas(),
            validate = { enable = true },
          },
        },
      })

      vim.lsp.config("emmet_language_server", {
        filetypes = { "html", "css", "javascriptreact", "typescriptreact" },
      })

      for _, name in ipairs(servers) do
        skip_angular(name)
      end
      vim.lsp.enable(servers)

      -- Force the pending didChange flush so pull-diagnostic clients (tsc, oxlint)
      -- re-request diagnostics as soon as you leave Insert or save — instead of
      -- waiting out the full debounce while stale errors stay painted.
      vim.api.nvim_create_autocmd({ "InsertLeave", "BufWritePost" }, {
        group = vim.api.nvim_create_augroup("LspFlushPullDiagnostics", { clear = true }),
        callback = function(ev)
          if not vim.api.nvim_buf_is_valid(ev.buf) then return end
          local name = vim.api.nvim_buf_get_name(ev.buf)
          if name ~= "" and not vim.uv.fs_stat(name) then return end
          for _, client in pairs(vim.lsp.get_clients({ bufnr = ev.buf })) do
            pcall(function()
              require("vim.lsp._changetracking").flush(client, ev.buf)
            end)
          end
        end,
      })

      -- After editing a CSS module, regenerate *.module.d.css.ts so `styles.foo`
      -- errors clear without waiting for the next `npm run css:types` / predev.
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = vim.api.nvim_create_augroup("CssModuleTypes", { clear = true }),
        pattern = "*.module.css",
        callback = function(ev)
          local root = vim.fs.root(ev.buf, { "package-lock.json", "package.json" })
          if not root then return end
          local script = vim.fs.joinpath(root, "scripts", "generate-css-types.mjs")
          if not vim.uv.fs_stat(script) then return end
          vim.system(
            { "npm", "run", "css:types", "--silent" },
            { cwd = root },
            function(obj)
              if obj.code ~= 0 then return end
              vim.schedule(function()
                for _, client in pairs(vim.lsp.get_clients({ name = "tsc" })) do
                  for bufnr in pairs(client.attached_buffers or {}) do
                    pcall(function()
                      require("vim.lsp._changetracking").flush(client, bufnr)
                    end)
                  end
                end
              end)
            end
          )
        end,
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
          map("n", "<leader>cm", function()
            vim.lsp.buf.code_action({ context = { only = { "source.addMissingImports.ts" } }, apply = true })
          end, "Add missing imports")
          map("n", "<leader>ch", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
          end, "Toggle inlay type hints")

          local client = vim.lsp.get_client_by_id(ev.data.client_id)
          if client and client.name == "eslint" then
            map("n", "<leader>cl", "<cmd>LspEslintFixAll<CR>", "Lint: fix all (ESLint)")
          elseif client and client.name == "oxlint" then
            map("n", "<leader>cl", "<cmd>LspOxlintFixAll<CR>", "Lint: fix all (oxlint)")
          end
        end,
      })
    end,
  },
}
