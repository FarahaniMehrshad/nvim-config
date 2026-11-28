-- Display Persian/Arabic text in the right order.
--
-- Neovim (and Windows Terminal) have no bidi support: RTL text is drawn left to right,
-- so Persian words look reversed. This draws every RTL run reversed (and shaped) as an
-- overlay over the real text. The buffer is never changed, so saving, searching and
-- editing still work on the real (logical-order) text.
--
-- * In insert mode the cursor line shows the real text, so you can see what you're editing.
-- * :RtlToggle turns the overlay on/off.
-- * Approximation of the Unicode bidi algorithm: good for Persian words and sentences
--   inside code (strings, templates, comments). Digits stay left to right inside a run.

local M = { enabled = true }
local ns = vim.api.nvim_create_namespace("user_rtl")

-- UTF-8 helpers ---------------------------------------------------------------

local function decode(s, i)
  local c = s:byte(i)
  if c < 0x80 then return c, 1 end
  if c < 0xE0 then return (c % 0x20) * 0x40 + s:byte(i + 1) % 0x40, 2 end
  if c < 0xF0 then return (c % 0x10) * 0x1000 + (s:byte(i + 1) % 0x40) * 0x40 + s:byte(i + 2) % 0x40, 3 end
  return (c % 0x08) * 0x40000 + (s:byte(i + 1) % 0x40) * 0x1000 + (s:byte(i + 2) % 0x40) * 0x40 + s:byte(i + 3) % 0x40, 4
end

local function encode(cp)
  if cp < 0x80 then return string.char(cp) end
  if cp < 0x800 then return string.char(0xC0 + math.floor(cp / 0x40), 0x80 + cp % 0x40) end
  return string.char(0xE0 + math.floor(cp / 0x1000), 0x80 + math.floor(cp / 0x40) % 0x40, 0x80 + cp % 0x40)
end

-- Character classes -----------------------------------------------------------

-- presentation forms: { isolated, final, initial, medial }; 2 entries = right-joining only
local forms = {
  [0x0622] = { 0xFE81, 0xFE82 }, [0x0623] = { 0xFE83, 0xFE84 }, [0x0624] = { 0xFE85, 0xFE86 },
  [0x0625] = { 0xFE87, 0xFE88 }, [0x0626] = { 0xFE89, 0xFE8A, 0xFE8B, 0xFE8C },
  [0x0627] = { 0xFE8D, 0xFE8E }, [0x0628] = { 0xFE8F, 0xFE90, 0xFE91, 0xFE92 },
  [0x0629] = { 0xFE93, 0xFE94 }, [0x062A] = { 0xFE95, 0xFE96, 0xFE97, 0xFE98 },
  [0x062B] = { 0xFE99, 0xFE9A, 0xFE9B, 0xFE9C }, [0x062C] = { 0xFE9D, 0xFE9E, 0xFE9F, 0xFEA0 },
  [0x062D] = { 0xFEA1, 0xFEA2, 0xFEA3, 0xFEA4 }, [0x062E] = { 0xFEA5, 0xFEA6, 0xFEA7, 0xFEA8 },
  [0x062F] = { 0xFEA9, 0xFEAA }, [0x0630] = { 0xFEAB, 0xFEAC }, [0x0631] = { 0xFEAD, 0xFEAE },
  [0x0632] = { 0xFEAF, 0xFEB0 }, [0x0633] = { 0xFEB1, 0xFEB2, 0xFEB3, 0xFEB4 },
  [0x0634] = { 0xFEB5, 0xFEB6, 0xFEB7, 0xFEB8 }, [0x0635] = { 0xFEB9, 0xFEBA, 0xFEBB, 0xFEBC },
  [0x0636] = { 0xFEBD, 0xFEBE, 0xFEBF, 0xFEC0 }, [0x0637] = { 0xFEC1, 0xFEC2, 0xFEC3, 0xFEC4 },
  [0x0638] = { 0xFEC5, 0xFEC6, 0xFEC7, 0xFEC8 }, [0x0639] = { 0xFEC9, 0xFECA, 0xFECB, 0xFECC },
  [0x063A] = { 0xFECD, 0xFECE, 0xFECF, 0xFED0 }, [0x0641] = { 0xFED1, 0xFED2, 0xFED3, 0xFED4 },
  [0x0642] = { 0xFED5, 0xFED6, 0xFED7, 0xFED8 }, [0x0643] = { 0xFED9, 0xFEDA, 0xFEDB, 0xFEDC },
  [0x0644] = { 0xFEDD, 0xFEDE, 0xFEDF, 0xFEE0 }, [0x0645] = { 0xFEE1, 0xFEE2, 0xFEE3, 0xFEE4 },
  [0x0646] = { 0xFEE5, 0xFEE6, 0xFEE7, 0xFEE8 }, [0x0647] = { 0xFEE9, 0xFEEA, 0xFEEB, 0xFEEC },
  [0x0648] = { 0xFEED, 0xFEEE }, [0x0649] = { 0xFEEF, 0xFEF0 },
  [0x064A] = { 0xFEF1, 0xFEF2, 0xFEF3, 0xFEF4 }, [0x067E] = { 0xFB56, 0xFB57, 0xFB58, 0xFB59 },
  [0x0686] = { 0xFB7A, 0xFB7B, 0xFB7C, 0xFB7D }, [0x0698] = { 0xFB8A, 0xFB8B },
  [0x06A9] = { 0xFB8E, 0xFB8F, 0xFB90, 0xFB91 }, [0x06AF] = { 0xFB92, 0xFB93, 0xFB94, 0xFB95 },
  [0x06CC] = { 0xFBFC, 0xFBFD, 0xFBFE, 0xFBFF },
}
-- lam + alef ligatures: { isolated, final }
local lam_alef = {
  [0x0622] = { 0xFEF5, 0xFEF6 }, [0x0623] = { 0xFEF7, 0xFEF8 },
  [0x0625] = { 0xFEF9, 0xFEFA }, [0x0627] = { 0xFEFB, 0xFEFC },
}
local mirror = { [40] = 41, [41] = 40, [91] = 93, [93] = 91, [123] = 125, [125] = 123, [60] = 62, [62] = 60,
  [0xAB] = 0xBB, [0xBB] = 0xAB }

local function is_mark(cp) -- harakat etc.: zero width, stay on their letter
  return (cp >= 0x064B and cp <= 0x065F) or cp == 0x0670 or (cp >= 0x06D6 and cp <= 0x06ED)
end
local function is_digit(cp)
  return (cp >= 48 and cp <= 57) or (cp >= 0x0660 and cp <= 0x0669) or (cp >= 0x06F0 and cp <= 0x06F9)
end
local function is_rtl(cp)
  return ((cp >= 0x0590 and cp <= 0x08FF) or (cp >= 0xFB1D and cp <= 0xFDFF) or (cp >= 0xFE70 and cp <= 0xFEFF))
    and not is_digit(cp) and not is_mark(cp)
end
-- neutrals that may sit inside an RTL run (between RTL words). Quotes, braces and
-- angle brackets are deliberately excluded: in code they delimit strings/tags, and
-- joining across them would swap neighbouring strings ('الف' : 'ب').
local function is_neutral(cp)
  return cp == 32 or cp == 0x200C or cp == 0x200D or cp == 0xA0 or cp == 0x060C or cp == 0x061B or cp == 0x061F
    or (cp < 128 and string.char(cp):match("[%.,!%?:;%-%(%)%[%]/]") ~= nil) or cp == 0xAB or cp == 0xBB
end
local closer = { [40] = 41, [91] = 93, [0xAB] = 0xBB }
local function joins_next(cp) return cp == 0x0640 or (forms[cp] and #forms[cp] == 4) end
local function joins_prev(cp) return cp == 0x0640 or forms[cp] ~= nil end

-- Shaping + reordering -----------------------------------------------------------

-- cps: codepoints of one RTL run in logical order -> visual-order string
local function render_run(cps)
  -- 1. clusters: { cp, marks }
  local cl = {}
  for _, cp in ipairs(cps) do
    if is_mark(cp) and #cl > 0 then
      table.insert(cl[#cl].marks, cp)
    else
      table.insert(cl, { cp = cp, marks = {} })
    end
  end

  -- 2. shape (logical order); produces tokens { text, digit }
  local tokens, i = {}, 1
  while i <= #cl do
    local c = cl[i]
    local prev, nxt = cl[i - 1], cl[i + 1]
    local jp = prev and joins_next(prev.cp) and joins_prev(c.cp)
    local text
    if c.cp == 0x0644 and nxt and lam_alef[nxt.cp] then
      text = encode(lam_alef[nxt.cp][jp and 2 or 1])
      for _, m in ipairs(c.marks) do text = text .. encode(m) end
      c = nxt
      i = i + 1
    else
      local f = forms[c.cp]
      local cp = c.cp
      if f then
        local jn = nxt and joins_next(c.cp) and joins_prev(nxt.cp)
        if jp and jn then cp = f[4] elseif jn then cp = f[3] elseif jp then cp = f[2] else cp = f[1] end
      elseif mirror[cp] then
        cp = mirror[cp]
      end
      text = (cp == 0x200C or cp == 0x200D) and "" or encode(cp)
    end
    for _, m in ipairs(c.marks) do text = text .. encode(m) end
    local digit = is_digit(c.cp)
    local last = tokens[#tokens]
    if digit and last and last.digit then
      last.text = last.text .. text -- numbers stay left to right
    else
      table.insert(tokens, { text = text, digit = digit })
    end
    i = i + 1
  end

  -- 3. reverse
  local out = {}
  for k = #tokens, 1, -1 do table.insert(out, tokens[k].text) end
  return table.concat(out)
end

-- returns { { start_byte(0-based), end_byte(exclusive), text } ... } for one line
function M.runs(line)
  if not line:find("[\216-\219\239]") then return {} end -- no Arabic-script bytes
  local chars, i = {}, 1
  while i <= #line do
    local cp, len = decode(line, i)
    table.insert(chars, { cp = cp, s = i - 1, e = i - 1 + len })
    i = i + len
  end

  local result, k = {}, 1
  while k <= #chars do
    if is_rtl(chars[k].cp) then
      local last, j = k, k + 1 -- extend over RTL, marks, digits and neutrals
      while j <= #chars do
        local cp = chars[j].cp
        if is_rtl(cp) or is_mark(cp) or is_digit(cp) then
          last = j
        elseif not is_neutral(cp) then
          break
        end
        j = j + 1
      end
      -- keep a closing bracket with its run when the opener is inside: "(تست)"
      local stack = {}
      for n = k, last do
        local cp = chars[n].cp
        if closer[cp] then table.insert(stack, closer[cp])
        elseif cp == stack[#stack] then table.remove(stack) end
      end
      while #stack > 0 and chars[last + 1] and chars[last + 1].cp == stack[#stack] do
        table.remove(stack)
        last = last + 1
      end
      local cps = {}
      for n = k, last do table.insert(cps, chars[n].cp) end
      table.insert(result, { chars[k].s, chars[last].e, render_run(cps) })
      k = last + 1
    else
      k = k + 1
    end
  end
  return result
end

-- Drawing ----------------------------------------------------------------------

local function hl_at(buf, row, col)
  local ok, caps = pcall(vim.treesitter.get_captures_at_pos, buf, row, col)
  if ok and caps and #caps > 0 then return "@" .. caps[#caps].capture end
end

vim.api.nvim_set_decoration_provider(ns, {
  on_win = function(_, win, buf)
    if not M.enabled or vim.bo[buf].buftype == "terminal" then return false end
    M._skip_row = nil
    if win == vim.api.nvim_get_current_win() and vim.fn.mode():match("^[iR]") then
      M._skip_row = vim.api.nvim_win_get_cursor(win)[1] - 1
    end
  end,
  on_line = function(_, _, buf, row)
    if row == M._skip_row then return end
    local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    if not line then return end
    for _, r in ipairs(M.runs(line)) do
      local s, e, text = r[1], r[2], r[3]
      -- overlay must cover exactly the cells the real text uses
      local want = vim.fn.strdisplaywidth(line:sub(s + 1, e))
      local have = vim.fn.strdisplaywidth(text)
      if have < want then text = text .. string.rep(" ", want - have) end
      vim.api.nvim_buf_set_extmark(buf, ns, row, s, {
        virt_text = { { text, hl_at(buf, row, s) } },
        virt_text_pos = "overlay",
        hl_mode = "combine",
        ephemeral = true,
      })
    end
  end,
})

-- show the real text on the cursor line while in insert mode
local last_row
vim.api.nvim_create_autocmd({ "InsertEnter", "InsertLeave", "CursorMovedI" }, {
  group = vim.api.nvim_create_augroup("UserRtl", { clear = true }),
  callback = function(ev)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    if ev.event == "CursorMovedI" and row == last_row then return end
    last_row = row
    vim.api.nvim__redraw({ win = 0, valid = false })
  end,
})

vim.api.nvim_create_user_command("RtlToggle", function()
  M.enabled = not M.enabled
  vim.cmd("redraw!")
  vim.notify("RTL overlay " .. (M.enabled and "on" or "off"))
end, { desc = "Toggle right-to-left display of Persian/Arabic text" })

return M
