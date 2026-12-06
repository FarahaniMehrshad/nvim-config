-- Map the characters returned by each Windows Persian keyboard to US Vim keys.
local shared = {
  ["ض"] = "q", ["ص"] = "w", ["ث"] = "e", ["ق"] = "r", ["ف"] = "t",
  ["غ"] = "y", ["ع"] = "u", ["ه"] = "i", ["خ"] = "o", ["ح"] = "p",
  ["ج"] = "[", ["چ"] = "]",
  ["ش"] = "a", ["س"] = "s", ["ی"] = "d", ["ب"] = "f", ["ل"] = "g",
  ["ا"] = "h", ["ت"] = "j", ["ن"] = "k", ["م"] = "l", ["ک"] = ";", ["گ"] = "'",
  ["ظ"] = "z", ["ط"] = "x", ["ز"] = "c", ["ر"] = "v", ["ذ"] = "b",
  ["د"] = "n", ["و"] = ",",
  ["ٌ"] = "W", ["ٍ"] = "E", ["آ"] = "H", ["ژ"] = "C", ["ء"] = "M", ["؟"] = "?",
}

-- Preserve ASCII keys. Some Persian symbols come from different keys on each layout.
local layouts = {
  standard = {
    ["۰"] = "0", ["۱"] = "1", ["۲"] = "2", ["۳"] = "3", ["۴"] = "4",
    ["۵"] = "5", ["۶"] = "6", ["۷"] = "7", ["۸"] = "8", ["۹"] = "9",
    ["٬"] = "@", ["٫"] = "#", ["٪"] = "%", ["×"] = "^", ["،"] = "&", ["ـ"] = "_",
    ["ْ"] = "Q", ["ً"] = "R", ["ُ"] = "T", ["ِ"] = "Y", ["َ"] = "U", ["ّ"] = "I",
    ["ؤ"] = "A", ["ئ"] = "S", ["ي"] = "D", ["إ"] = "F", ["أ"] = "G",
    ["ة"] = "J", ["»"] = "K", ["«"] = "L", ["؛"] = '"',
    ["ك"] = "Z", ["ٰ"] = "V", ["ٔ"] = "N", ["پ"] = "m",
    [vim.fn.nr2char(0x200C)] = "B", -- ZWNJ (Shift+B)
    [vim.fn.nr2char(0x200D)] = "`", -- ZWJ (backtick)
  },
  legacy = {
    ["÷"] = "`", ["×"] = "~", ["پ"] = "\\", ["ئ"] = "m", ["ً"] = "Q", ["،"] = "T",
    ["؛"] = "Y", ["َ"] = "A", ["ُ"] = "S", ["ِ"] = "D", ["ّ"] = "F", ["ۀ"] = "G",
    ["ـ"] = "J", ["«"] = "K", ["»"] = "L", ["ة"] = "Z", ["ي"] = "X", ["ؤ"] = "V",
    ["إ"] = "B", ["أ"] = "N",
  },
}

local active_keys
local keys_by_latin
local alias_prefix = "Persian keyboard: "

-- Keep special key names such as <C-W> intact when translating literal keys.
local function localize_lhs(lhs)
  local parts = {}
  local offset = 1
  while offset <= #lhs do
    local first, last = lhs:find("<[^<>]+>", offset)
    local literal = lhs:sub(offset, first and first - 1 or #lhs)
    parts[#parts + 1] = (literal:gsub(".", keys_by_latin))
    if not first then break end
    parts[#parts + 1] = lhs:sub(first, last)
    offset = last + 1
  end
  return table.concat(parts)
end

-- 'langmap' handles built-in motions. Mappings need a localized LHS to be found.
local function sync_mappings(buffer)
  local modes = buffer and { "n", "x", "o" } or { "n", "x", "o", "i", "c" }
  for _, mode in ipairs(modes) do
    local mappings = buffer and vim.api.nvim_buf_get_keymap(buffer, mode) or vim.api.nvim_get_keymap(mode)
    local originals = {}
    local aliases = {}
    for _, mapping in ipairs(mappings) do
      if mapping.desc and vim.startswith(mapping.desc, alias_prefix) then
        aliases[mapping.lhs] = mapping.desc
      else
        originals[mapping.lhs] = mapping
      end
    end

    local function sync_alias(lhs, alias)
      if alias == lhs or originals[alias] then return end
      local desc = alias_prefix .. lhs
      if aliases[alias] ~= desc then
        local mapping = originals[lhs]
        vim.keymap.set(mode, alias, lhs, {
          buffer = buffer, desc = desc, remap = true,
          nowait = mapping ~= nil and mapping.nowait == 1,
          silent = mapping ~= nil and mapping.silent == 1,
        })
      end
      aliases[alias] = nil
    end

    if mode ~= "i" and mode ~= "c" then
      for lhs in pairs(originals) do
        if not vim.startswith(lhs, "<Plug>") and not vim.startswith(lhs, "<SNR>") then
          sync_alias(lhs, localize_lhs(lhs))
        end
      end
    end

    if not buffer then
      -- Extended terminal input can report Ctrl with the active layout's letter.
      -- Forward the chord to Neovim so built-in commands and existing mappings work.
      for key, character in pairs(keys_by_latin) do
        if key:match("^[a-z]$") then
          sync_alias("<C-" .. key:upper() .. ">", "<C-" .. character .. ">")
        end
      end
    end

    for alias in pairs(aliases) do
      vim.keymap.del(mode, alias, { buffer = buffer })
    end
  end
end

local function set_layout(layout)
  if not layouts[layout] then
    error("Use PersianLayout standard or PersianLayout legacy")
  end

  active_keys = vim.tbl_extend("force", shared, layouts[layout])
  keys_by_latin = {}
  local pairs_for_langmap = {}
  for character, key in pairs(active_keys) do
    keys_by_latin[key] = character
    pairs_for_langmap[#pairs_for_langmap + 1] = character .. vim.fn.escape(key, [[;,"|\]])
  end
  vim.o.langmap = table.concat(pairs_for_langmap, ",")
  vim.o.langremap = false

  sync_mappings()
  for _, buffer in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buffer) then sync_mappings(buffer) end
  end
end

local mappings_group = vim.api.nvim_create_augroup("PersianKeyboardMappings", { clear = true })
vim.api.nvim_create_autocmd("User", {
  group = mappings_group,
  pattern = "LazyLoad",
  callback = vim.schedule_wrap(function()
    sync_mappings()
    sync_mappings(vim.api.nvim_get_current_buf())
  end),
})
vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
  group = mappings_group,
  callback = vim.schedule_wrap(function(event)
    if vim.api.nvim_buf_is_loaded(event.buf) then sync_mappings(event.buf) end
  end),
})

set_layout(vim.g.persian_keyboard_layout or "standard")
vim.api.nvim_create_user_command("PersianLayout", function(command)
  set_layout(command.args)
  vim.g.persian_keyboard_layout = command.args
  vim.api.nvim_exec_autocmds("User", { pattern = "PersianLayoutChanged" })
end, { nargs = 1, complete = function() return { "standard", "legacy" } end })

-- Translate the first Ex command name while preserving searches and command arguments.
vim.api.nvim_create_autocmd("CmdlineChanged", {
  group = vim.api.nvim_create_augroup("PersianExCommands", { clear = true }),
  pattern = ":",
  callback = function()
    local line, pos = vim.fn.getcmdline(), vim.fn.getcmdpos()
    local before_cursor = line:sub(1, pos - 1)
    local prefix, name = before_cursor:match("^(%s*%%?)([%w\128-\255]+)$")
    if not name then
      prefix, name = before_cursor:match("^(%s*'<,'>%s*)([%w\128-\255]+)$")
    end
    if not name then return end

    local translated = name:gsub("[\194-\244][\128-\191]*", function(character)
      local key = active_keys[character]
      return key and key:match("^%w$") or character
    end)
    if translated ~= name then
      local head = prefix .. translated
      vim.fn.setcmdline(head .. line:sub(pos), #head + 1)
    end
  end,
})
