# nvim config

My Neovim configuration for Angular and TypeScript work. [lazy.nvim](https://github.com/folke/lazy.nvim) manages plugins, and Mason installs Prettier and StyLua.

See [CHEATSHEET.md](CHEATSHEET.md) for keymaps and commands.

## Windows setup

1. Install Neovim **0.12 or newer**, Git **2.41 or newer**, Node.js with npm, ripgrep (`rg`), and fd. Put them on `PATH`.
2. For Tree-sitter, put `curl`, `tar`, Tree-sitter CLI **0.26.1 or newer**, and a C compiler on `PATH`. Use a standalone Tree-sitter CLI from your package manager and either MinGW-w64 GCC or the MSVC `cl` toolchain.
3. For the configured icons, install a Nerd Font and select it as the font for your Windows Terminal profile. For Persian input in Windows Terminal, add the **US** keyboard and your preferred Persian layout in Windows settings.

Clone from PowerShell. If `$env:LOCALAPPDATA\nvim` already contains a config, back it up or update that checkout before cloning.

```powershell
git clone https://github.com/FarahaniMehrshad/nvim-config "$env:LOCALAPPDATA\nvim"
nvim
```

Wait for the first-run plugin and Tree-sitter installs to finish. Run `:MasonToolsInstall` to install any missing formatters, then restart Neovim. `:checkhealth` checks the setup, and `:Lazy restore` reapplies the versions in `lazy-lock.json` to an existing plugin install.

## Notes

- **Angular build errors** come from the project’s `npm run start` output. From your Angular project, run `& "$env:LOCALAPPDATA\nvim\angular-start.ps1"` in an external PowerShell terminal. Use `Space qe` in Neovim to view and jump to errors.
- **Persian / Arabic text** is displayed right-to-left via an overlay. `:RtlToggle` turns it off. Windows Terminal uses the US layout for shortcuts while Neovim has focus. Use `Ctrl+^` in Insert mode or search, or `:PersianInput`, to toggle Persian text.
- **Git Workbench** is installed by lazy.nvim from the GitHub repository at the commit in `lua/mehrshad/plugins/git-workbench.lua`. Open it with `Space w w` or `:GitWorkbench`. For local development, set `NVIM_GIT_WORKBENCH_DEV` to your checkout before starting Neovim. To adopt a newer published commit, update the plugin spec and run `:Lazy update git-workbench.nvim` to refresh `lazy-lock.json`. [Git Workbench](https://github.com/FarahaniMehrshad/git-workbench.nvim)
- **Python provider** uses Neovim’s discovery by default. If you use Python-based plugins with a dedicated environment, set `NVIM_PYTHON3_HOST_PROG` to its Python executable with `pynvim` installed.
- **Folder restore** remembers your open files after you quit. Run `nvim` or `nvim .` in the same folder to reopen them. Session snapshots, undo history, and Angular logs are local to each Windows installation.
