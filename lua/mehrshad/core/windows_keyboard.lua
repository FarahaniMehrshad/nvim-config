if vim.fn.has("win32") ~= 1 or not vim.env.WT_SESSION then return end

local ffi = require("ffi")
ffi.cdef[[
  void *__stdcall GetForegroundWindow(void);
  int __stdcall GetClassNameA(void *, char *, int);
  unsigned long __stdcall GetWindowThreadProcessId(void *, unsigned long *);
  void *__stdcall GetKeyboardLayout(unsigned long);
  int __stdcall GetKeyboardLayoutList(int, void **);
  intptr_t __stdcall SendMessageTimeoutW(void *, unsigned int, uintptr_t, intptr_t,
                                         unsigned int, unsigned int, uintptr_t *);
]]
local user32 = ffi.load("user32")

local function layout_id(layout)
  return tonumber(ffi.cast("uint32_t", layout))
end

local layout_count = user32.GetKeyboardLayoutList(0, nil)
if layout_count == 0 then return end
local layouts = ffi.new("void *[?]", layout_count)
local english
for i = 0, user32.GetKeyboardLayoutList(layout_count, layouts) - 1 do
  if layout_id(layouts[i]) == 0x04090409 then
    english = layouts[i]
    break
  end
end
if not english then return end

local function has_terminal_ui()
  for _, ui in ipairs(vim.api.nvim_list_uis()) do
    local client = vim.api.nvim_get_chan_info(ui.chan).client
    if ui.stdin_tty and ui.stdout_tty and client and client.name == "nvim-tui" then return true end
  end
  return false
end

local function change_layout(hwnd, thread, layout)
  if user32.GetForegroundWindow() ~= hwnd then return false end

  -- WM_INPUTLANGCHANGEREQUEST, with a bounded synchronous wait for Terminal.
  local sent = user32.SendMessageTimeoutW(hwnd, 0x0050, 0, ffi.cast("intptr_t", layout), 3, 100, nil)
  return sent ~= 0 and user32.GetKeyboardLayout(thread) == layout
end

local observed_layout, text_keymap, persian_input_enabled

local function set_text_keymap(profile, enabled)
  local keymap = "persian-windows-" .. profile
  vim.o.keymap = keymap
  persian_input_enabled = enabled
  vim.o.iminsert = enabled and 1 or 0
  vim.o.imsearch = -1
  return keymap
end

local function layout_profile(layout)
  local id = layout_id(layout)
  local persian = bit.band(id, 0xFFFF) == 0x0429
  local default_profile = vim.g.persian_keyboard_layout == "legacy" and "legacy" or "standard"
  local profile = persian and (id == 0x04290429 and "legacy" or "standard") or default_profile
  return persian, profile
end

local function select_persian_keymap(layout)
  local persian, profile = layout_profile(layout)
  return set_text_keymap(profile, persian)
end

local timer = assert(vim.uv.new_timer())
local host_window, host_thread, outside_layout
local ui_focused = false

local function sync_layout(entering)
  if not host_window or user32.GetForegroundWindow() ~= host_window then return end

  local current = user32.GetKeyboardLayout(host_thread)
  if current == nil then return end
  if current == english then
    observed_layout = english
    if not text_keymap then
      text_keymap = select_persian_keymap(current)
    elseif entering and vim.bo.buftype ~= "terminal" then
      local profile = vim.g.persian_keyboard_layout == "legacy" and "legacy" or "standard"
      text_keymap = set_text_keymap(profile, persian_input_enabled)
    end
    return
  end

  local is_persian, profile = layout_profile(current)
  if entering then
    observed_layout = current
    if not text_keymap then
      text_keymap = set_text_keymap(profile, is_persian)
    elseif vim.bo.buftype ~= "terminal" then
      text_keymap = set_text_keymap(profile, persian_input_enabled)
    end
  elseif current ~= observed_layout then
    observed_layout = current
    if vim.bo.buftype ~= "terminal" then
      if is_persian then persian_input_enabled = not persian_input_enabled end
      text_keymap = set_text_keymap(profile, is_persian and persian_input_enabled)
    end
  end

  -- Return the physical keyboard to US; Alt+Shift toggles Neovim's text input state.
  if change_layout(host_window, host_thread, english) then
    observed_layout = english
    outside_layout = current
  end
end

local function release_terminal()
  if not timer:is_closing() then timer:stop() end
  if host_window and outside_layout and outside_layout ~= english
    and user32.GetKeyboardLayout(host_thread) == english then
    change_layout(host_window, host_thread, outside_layout)
  end
  host_window, host_thread, outside_layout = nil, nil, nil
  observed_layout = nil
end

local function acquire_terminal()
  if not ui_focused or host_window or (vim.fn.mode(1) == "t" and not vim.b.folder_terminal) then return end

  local hwnd = user32.GetForegroundWindow()
  if hwnd == nil then return end
  local class = ffi.new("char[64]")
  local length = user32.GetClassNameA(hwnd, class, 64)
  if ffi.string(class, length) ~= "CASCADIA_HOSTING_WINDOW_CLASS" then return end

  host_window = hwnd
  host_thread = user32.GetWindowThreadProcessId(hwnd, nil)
  outside_layout = user32.GetKeyboardLayout(host_thread)
  sync_layout(true)
  -- Keep Vim's command keys on US; Alt+Shift toggles text entry in the editor.
  timer:start(60, 60, vim.schedule_wrap(function() sync_layout(false) end))
end

local group = vim.api.nvim_create_augroup("WindowsTerminalKeyboard", { clear = true })
vim.api.nvim_create_autocmd({ "UIEnter", "FocusGained" }, {
  group = group,
  callback = function()
    ui_focused = has_terminal_ui()
    acquire_terminal()
  end,
})
vim.api.nvim_create_autocmd({ "FocusLost", "UILeave" }, {
  group = group,
  callback = function()
    ui_focused = false
    release_terminal()
  end,
})
vim.api.nvim_create_autocmd("ModeChanged", {
  group = group,
  pattern = { "*:t", "t:*" },
  callback = function()
    if vim.v.event.new_mode == "t" and not vim.b.folder_terminal then release_terminal() else acquire_terminal() end
  end,
})
vim.api.nvim_create_autocmd("BufEnter", {
  group = group,
  callback = function()
    if not text_keymap or vim.bo.buftype == "terminal" then return end
    if vim.bo.keymap ~= text_keymap then vim.bo.keymap = text_keymap end
    vim.bo.iminsert = persian_input_enabled and 1 or 0
  end,
})
vim.api.nvim_create_autocmd("User", {
  group = group,
  pattern = "PersianLayoutChanged",
  callback = function()
    if text_keymap then
      text_keymap = set_text_keymap(vim.g.persian_keyboard_layout, persian_input_enabled)
    end
  end,
})
vim.api.nvim_create_autocmd("VimLeavePre", {
  group = group,
  callback = function()
    ui_focused = false
    release_terminal()
    timer:close()
  end,
})
vim.api.nvim_create_user_command("PersianInput", function()
  if not text_keymap then
    vim.notify("PersianInput needs Neovim's focused Windows Terminal UI", vim.log.levels.INFO)
    return
  end
  persian_input_enabled = not persian_input_enabled
  vim.bo.iminsert = persian_input_enabled and 1 or 0
  vim.o.imsearch = -1
end, { desc = "Toggle Persian text entry" })
