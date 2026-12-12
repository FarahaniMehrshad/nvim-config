# Neovim Cheat Sheet

`Space` is the **leader** key. Press `Space` and wait to see every shortcut (which-key).

---

## General

| Key | Mode | Action |
|---|---|---|
| `jj` | Insert | Exit insert mode |
| `Space nh` | Normal | Clear search highlights |
| `x` | Normal | Delete character (without copying it) |
| D | Visual | Delete selection without yanking |
| Space Space | Normal | Toggle between the current and previous buffer |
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
| Ctrl + `` ` `` / `Space tt` | Toggle terminal in the focused file's folder |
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
| `Space E` | Reveal current file in explorer |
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
| `Space fn` | Search file contents in the nearest `node_modules` directory |
| `Space fc` | Search word under cursor |
| `Space fb` | Open buffers |
| `Page Up` | Previous file tab (Normal mode) |
| `Page Down` | Next file tab (Normal mode) |
| `Space fr` | Recent files |
| `Space fh` | Help tags |

**Inside Telescope:** `Ctrl+j` / `Ctrl+k` move down / up, `Enter` open, `Ctrl+v` / `Ctrl+x` open in split, `Esc` close.

---

## AI Agents (sidekick.nvim: Codex, Cursor)

| Key | Mode | Action |
|---|---|---|
| `Space ax` / `Space au` | Normal | Open / hide Codex / Cursor agent in the right panel |
| `Space aa` | Normal | Toggle the last-used agent |
| `Space as` | Normal | Pick an agent |
| `Space av` | Visual | Send the selection (file + line range + text) to the agent |
| `Space at` | Normal/Visual | Send "this" (cursor position or selection) |
| `Space af` | Normal | Send the current file |
| `Space ap` | Normal/Visual | Pick a prompt (explain, fix, review, tests…) |
| `Space ad` | Normal | Close the agent session |
| `Ctrl+.` | Any | Jump between editor and agent panel |

**Inside the agent panel:** `Ctrl+q` normal mode, `q` (Normal) hide, `Ctrl+p` insert a prompt/context, `Ctrl+f` / `Ctrl+b` pick a file / buffer to mention, `Ctrl+h` back to the editor.

---

## Line Marks

| Key | Action |
|---|---|
| `Space m m` | Add or remove a mark on the current line |
| `Space m l` | List this file’s marks in Telescope. Press `Enter` to jump |

Use `ma` to set mark `a` yourself, or `'a` to jump directly to it.

---

## Angular Build Errors

In an external PowerShell terminal opened in your Angular project, run `& "$env:LOCALAPPDATA\nvim\angular-start.ps1"`. It runs `npm run start` there and logs the output. In Neovim, press `Space qe` to open the error dialog. Type to filter, press Enter to jump to the selected error, or press Esc to close. The errors are also loaded into quickfix. Use `:cnext` / `:cprev` to navigate; `:AngularQuickfix` runs the same action.

---

## React / TypeScript Code Intelligence (LSP)

Language servers start in React/TypeScript projects and **skip any project with `angular.json`**. TypeScript 7+ projects (the current Vite template) use the project's own `tsc --lsp`; older ones use vtsls. Lint warnings come from oxlint (`.oxlintrc.json`) or ESLint (`eslint.config.js`), whichever the project uses.

| Key | Mode | Action |
|---|---|---|
| `gd` | Normal | Go to definition |
| `gR` | Normal | Show references |
| `gi` / `gt` | Normal | Go to implementation / type definition |
| `K` | Normal | Hover docs and types (press `K` again to enter the popup) |
| `Ctrl+s` | Insert | Signature help (function / prop parameters) |
| `Space ca` | Normal/Visual | Code actions (quick fix, auto-import, extract…) |
| `Space rn` | Normal | Rename symbol across the project |
| `Space ci` / `Space cm` | Normal | Organize imports / add missing imports |
| `Space cl` | Normal | Lint: fix all fixable problems in this file |
| `Space ch` | Normal | Toggle inlay type hints |
| `Space d` / `Space D` | Normal | Line diagnostics / all diagnostics in this file |
| `]d` / `[d` | Normal | Next / previous diagnostic |
| `Space rs` | Normal | Restart language servers |
| `:checkhealth vim.lsp` | | See which servers are attached |

**React snippets** in .tsx/.jsx (type the prefix, accept, then `Tab` through the fields): `rafce` component named after the file + `export default`, `rafc` exported component, `us` useState, `ue` / `uec` useEffect (with cleanup), `imd` `import { } from`, `clg` console.log.

---
## Completion (blink.cmp)

| Key | Action |
|---|---|
| `Ctrl+Space` | Open completion menu |
| `Tab` / `Shift+Tab` | Next / previous suggestion (or jump through snippet fields) |
| `Ctrl+n` / `Ctrl+p` | Next / previous suggestion |
| `Enter` or `Ctrl+y` | Accept suggestion |
| `Ctrl+e` | Close menu |
| `Ctrl+b` / `Ctrl+f` | Scroll documentation |

**Emmet:** in HTML, JSX/TSX and CSS type e.g. `div.card>ul>li*3` and accept the Emmet suggestion (outside Angular projects; in JSX it writes `className`).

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
| `gcc` | Toggle comment on line (`{/* */}` inside JSX, `//` elsewhere in .tsx) |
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
| `:Mason` | Manage formatters and language servers |
| `:TSUpdate` | Update Tree-sitter parsers |
| `:checkhealth` | Diagnose problems |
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
| `lua/mehrshad/plugins/lsp.lua` | React/TypeScript language servers + LSP keymaps |
| `lua/mehrshad/plugins/completion.lua` | Autocompletion |
| `lua/mehrshad/plugins/formatting.lua` | Prettier / formatting |
| `lua/mehrshad/plugins/ai.lua` | AI agent panel (Codex, Cursor) |
| `lua/mehrshad/plugins/treesitter.lua` | Syntax highlighting parsers |
| `lua/mehrshad/plugins/colorscheme.lua` | cyberdream theme |
