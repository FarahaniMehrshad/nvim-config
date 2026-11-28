# Neovim Cheat Sheet

`Space` is the **leader** key. Press `Space` and wait to see every shortcut (which-key).

---

## General

| Key | Mode | Action |
|---|---|---|
| `jj` | Insert | Exit insert mode |
| `Space nh` | Normal | Clear search highlights |
| `x` | Normal | Delete character (without copying it) |
| `Space +` / `Space -` | Normal | Increment / decrement number |
| `J` / `K` | Visual | Move selected lines down / up |
| `u` / `Ctrl+r` | Normal | Undo / redo (undo history survives restarts) |
| `Space ?` or `:Cheatsheet` | Normal | Open this cheat sheet (`q` / `Esc` to close) |

## Windows (splits) & Tabs

| Key | Action |
|---|---|
| `Space sv` | Split vertically |
| `Space sh` | Split horizontally |
| `Space se` | Make splits equal size |
| `Space sx` | Close current split |
| `Space sm` | Maximize / restore current split |
| `Ctrl+h` / `Ctrl+j` / `Ctrl+k` / `Ctrl+l` | Move to left / down / up / right window |
| `Ctrl+w w` | Cycle through windows |
| `Ctrl+w p` | Jump to previous window |
| `Space to` | New tab |
| `Space tx` | Close tab |
| `Space tn` / `Space tp` | Next / previous tab |

---

## File Explorer (nvim-tree)

| Key | Action |
|---|---|
| `Space e` | Toggle explorer |
| `Space E` | Toggle explorer and reveal current file |
| `Ctrl+h` / `Ctrl+l` | Focus explorer / back to editor |

**Inside the tree:**

| Key | Action |
|---|---|
| `Enter` / `o` | Open file / expand folder |
| `Backspace` | Collapse parent folder |
| `W` / `E` | Collapse all / expand all |
| `a` | New file (end with `/` for a folder) |
| `r` | Rename |
| `d` | Delete |
| `x` / `c` / `p` | Cut / copy / paste |
| `y` / `Y` | Copy name / relative path |
| `H` | Toggle dotfiles |
| `I` | Toggle git-ignored files |
| `Ctrl+v` / `Ctrl+x` | Open in vertical / horizontal split |
| `g?` | Show all tree shortcuts |

---

## Find (Telescope)

| Key | Action |
|---|---|
| `Space ff` | Find files |
| `Space fs` | Search text in project (live grep) |
| `Space fc` | Search word under cursor |
| `Space fb` | Open buffers |
| `Space fr` | Recent files |
| `Space fh` | Help tags |

**Inside Telescope:** `Ctrl+j` / `Ctrl+k` move down / up, `Enter` open, `Ctrl+v` / `Ctrl+x` open in split, `Esc` close.

---

## Code Intelligence (LSP)

Active for Angular, TypeScript, HTML, CSS/SCSS, JSON, Lua, Emmet.

| Key | Mode | Action |
|---|---|---|
| `gd` | Normal | Go to definition |
| `gD` | Normal | Go to declaration |
| `gR` | Normal | Show references |
| `gi` | Normal | Go to implementation |
| `gt` | Normal | Go to type definition |
| `K` | Normal | Hover documentation |
| `Ctrl+s` | Insert | Signature help (function parameters) |
| `Space ca` | Normal/Visual | Code actions (quick fix, auto-import) |
| `Space rn` | Normal | Rename symbol |
| `Space ci` | Normal | Organize imports |
| `Space d` | Normal | Show diagnostics for current line |
| `Space D` | Normal | List all diagnostics in buffer |
| `]d` / `[d` | Normal | Next / previous diagnostic |
| `Space rs` | Normal | Restart LSP |
| `Ctrl+o` / `Ctrl+i` | Normal | Jump back / forward (after `gd` etc.) |

---

## Autocompletion (blink.cmp)

| Key | Action |
|---|---|
| `Ctrl+Space` | Open completion menu |
| `Tab` / `Shift+Tab` | Next / previous suggestion (or jump through snippet fields) |
| `Ctrl+n` / `Ctrl+p` | Next / previous suggestion |
| `Enter` or `Ctrl+y` | Accept suggestion |
| `Ctrl+e` | Close menu |
| `Ctrl+b` / `Ctrl+f` | Scroll documentation |

**Emmet:** in HTML/templates type e.g. `div.card>ul>li*3` and accept the Emmet suggestion.

---

## Formatting

| Key | Action |
|---|---|
| `Space mp` | Format file (or selection) with Prettier |

Format-on-save is off; enable it in `lua/mehrshad/plugins/formatting.lua`.

---

## Git (gitsigns + Telescope)

| Key | Action |
|---|---|
| `]h` / `[h` | Next / previous changed hunk |
| `Space gp` | Preview hunk |
| `Space gr` | Reset (discard) hunk |
| `Space gB` | Blame current line |
| `Space gs` | Git status (changed files with diff preview) |
| `Space gc` | Project commits |
| `Space gfc` | Commits for current file |
| `Space gb` | Branches (Enter to checkout) |

---

## Editing Helpers

**Comments (built-in)**

| Key | Action |
|---|---|
| `gcc` | Toggle comment on line |
| `gc{motion}` | Comment motion, e.g. `gcap` (paragraph), `gc3j` |
| `gc` (Visual) | Comment selection |

**Surround (vim-surround)**

| Key | Example | Result |
|---|---|---|
| `ys{motion}{char}` | `ysiw"` | `word` → `"word"` |
| `cs{old}{new}` | `cs"'` | `"word"` → `'word'` |
| `ds{char}` | `ds"` | `"word"` → `word` |
| `S{char}` (Visual) | select + `S<div>` | wrap selection in a tag |

**Replace with register (vim-ReplaceWithRegister)**

| Key | Action |
|---|---|
| `gr{motion}` | Replace text with yanked text, e.g. `griw` |
| `grr` | Replace whole line with yanked text |
| `gr` (Visual) | Replace selection |

**Auto-pairs / auto-tag:** brackets, quotes and HTML closing tags are inserted automatically; renaming an opening tag renames the closing one.

---

## Useful Commands

| Command | Purpose |
|---|---|
| `:Lazy` | Manage / update plugins |
| `:Mason` | Manage language servers and tools |
| `:TSUpdate` | Update Tree-sitter parsers |
| `:checkhealth` | Diagnose problems |
| `:LspInfo` / `:checkhealth vim.lsp` | See which language servers are attached |
| `:Telescope keymaps` | Search all keymaps |
| `:RtlToggle` | Toggle right-to-left display of Persian text (display only; insert mode shows the real text on the cursor line) |

---

## Config Files

All in `%LOCALAPPDATA%\nvim\`:

| File | Contents |
|---|---|
| `lua/mehrshad/core/options.lua` | Editor options, diagnostics |
| `lua/mehrshad/core/keymaps.lua` | General keymaps |
| `lua/mehrshad/core/rtl.lua` | Right-to-left display of Persian/Arabic text |
| `lua/mehrshad/plugins/editor.lua` | Explorer, Telescope, git, UI plugins |
| `lua/mehrshad/plugins/lsp.lua` | Language servers + LSP keymaps |
| `lua/mehrshad/plugins/completion.lua` | Autocompletion |
| `lua/mehrshad/plugins/formatting.lua` | Prettier / formatting |
| `lua/mehrshad/plugins/treesitter.lua` | Syntax highlighting parsers |
| `lua/mehrshad/plugins/colorscheme.lua` | cyberdream theme |
