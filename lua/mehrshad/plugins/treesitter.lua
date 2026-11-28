-- Syntax highlighting / indentation via Tree-sitter.
-- Parsers are compiled locally: needs `tree-sitter` CLI (npm i -g tree-sitter-cli) + gcc.
local parsers = {
  "angular", "typescript", "javascript", "tsx", "html", "css", "scss",
  "json", "yaml", "lua", "vim", "vimdoc", "query",
  "markdown", "markdown_inline", "bash", "regex", "gitignore",
}

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  init = function()
    -- tree-sitter CLI defaults to MSVC (cl.exe) on Windows; use MinGW gcc instead
    if vim.fn.has("win32") == 1 and vim.fn.executable("cl") == 0 then
      vim.env.CC = "gcc"
    end
  end,
  config = function()
    require("nvim-treesitter").install(parsers)

    vim.api.nvim_create_autocmd("FileType", {
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
        if lang and pcall(vim.treesitter.start, args.buf, lang) then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
        end
      end,
    })
  end,
}
