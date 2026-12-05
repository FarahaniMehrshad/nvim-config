# nvim config

My Neovim configuration, set up mainly for Angular / TypeScript work. Uses
[lazy.nvim](https://github.com/folke/lazy.nvim) for plugins and Mason for language servers.

See [CHEATSHEET.md](CHEATSHEET.md) for keymaps and commands.

## Requirements

- Neovim 0.11+ (tested on 0.12)
- git
- Node.js + npm (language servers, prettier)
- A C compiler (gcc / MinGW on Windows) and the tree-sitter CLI: `npm i -g tree-sitter-cli`
- ripgrep and fd (Telescope)
- A Nerd Font in the terminal

## Install

Clone into Neovim's config directory:

```sh
# Windows (PowerShell)
git clone https://github.com/FarahaniMehrshad/nvim-config "$env:LOCALAPPDATA\nvim"

# Linux / macOS
git clone https://github.com/FarahaniMehrshad/nvim-config ~/.config/nvim
```

Start `nvim`. lazy.nvim installs the plugins (versions pinned in `lazy-lock.json`), Mason
installs the language servers, and nvim-treesitter compiles the parsers. Restart once it's done.

## Notes

- **Angular language server is pinned to 18.2.0** to match Angular 18 projects. Newer servers
  crash against an older project's `@angular/language-service`. Change the version in
  `lua/mehrshad/plugins/lsp.lua` when your projects move to a newer Angular.
- **Persian / Arabic text** is displayed right-to-left via an overlay
  (`lua/mehrshad/core/rtl.lua`), since Neovim and most terminals have no bidi support.
  `:RtlToggle` turns it off.
- **Git Workbench** is bundled under `vendor/git-workbench.nvim` and requires Git 2.41+
  for its commands. Open it with `Space w w` or `:GitWorkbench`. This config uses the
  development checkout at `E:/codes/git-workbench.nvim` when it is available.
