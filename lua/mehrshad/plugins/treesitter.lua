-- Syntax highlighting / indentation via Tree-sitter.
-- Parsers are compiled locally with the Tree-sitter CLI and a C compiler.
local parsers = {
  "angular", "typescript", "javascript", "tsx", "html", "css", "scss",
  "json", "yaml", "lua", "vim", "vimdoc", "query",
  "markdown", "markdown_inline", "bash", "regex", "gitignore",
}

local foldexpr = "v:lua.vim.treesitter.foldexpr()"

local function setup_template_folds(buf)
  local filetype = vim.bo[buf].filetype
  if filetype ~= "htmlangular" and filetype ~= "typescript" then return end

  local parser = vim.treesitter.get_parser(buf)
  if not parser then return end
  if filetype == "typescript" then
    parser:parse(true)
    if not parser:children().angular then return end
  end

  for _, win in ipairs(vim.fn.win_findbuf(buf)) do
    local options = vim.wo[win][0]
    if options.foldexpr ~= foldexpr then
      options.foldexpr = foldexpr
      options.foldmethod = "expr"
      options.foldlevel = 99
    end
  end
end

return {
  "nvim-treesitter/nvim-treesitter",
  branch = "main",
  lazy = false,
  build = ":TSUpdate",
  init = function()
    vim.filetype.add({
      pattern = { [".*%.component%.html"] = "htmlangular" },
    })

    -- tree-sitter CLI defaults to MSVC (cl.exe) on Windows; use MinGW gcc instead
    if vim.fn.has("win32") == 1 and vim.fn.executable("cl") == 0 then
      vim.env.CC = "gcc"
    end
  end,
  config = function()
    require("nvim-treesitter").install(parsers)

    local group = vim.api.nvim_create_augroup("MehrshadTreesitter", { clear = true })
    vim.api.nvim_create_autocmd("FileType", {
      group = group,
      callback = function(args)
        local lang = vim.treesitter.language.get_lang(vim.bo[args.buf].filetype)
        if lang and pcall(vim.treesitter.start, args.buf, lang) then
          vim.bo[args.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
          setup_template_folds(args.buf)
        end
      end,
    })

    vim.api.nvim_create_autocmd("BufWinEnter", {
      group = group,
      callback = function(args)
        setup_template_folds(args.buf)
      end,
    })
  end,
}
