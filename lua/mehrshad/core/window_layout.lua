-- Keep side panels readable when new splits open.
-- Editors take leftover space; explorer/agent keep preferred widths and hard mins.

local api = vim.api

local AGENT_MIN = 56
local AGENT_PREFERRED = 80
local EDITOR_MIN = 48
local SIDEBAR_MIN = 22

local pending = false
local applying = false

local function sidebar_preferred()
  return math.max(SIDEBAR_MIN, math.min(35, math.floor(vim.o.columns / 5)))
end

local function workbench_preferred()
  return math.max(SIDEBAR_MIN, math.min(38, math.floor(vim.o.columns / 5)))
end

local function classify(win)
  if not api.nvim_win_is_valid(win) then return nil end
  local config = api.nvim_win_get_config(win)
  if config.relative ~= "" or config.external then return nil end
  if vim.wo[win].winfixbuf then return "ui" end

  local buf = api.nvim_win_get_buf(win)
  local ft = vim.bo[buf].filetype
  if ft == "NvimTree" then return "explorer" end
  if vim.b[buf].git_workbench then return "workbench" end
  if ft == "sidekick_terminal" or vim.w[win].sidekick_cli then return "agent" end
  if vim.b[buf].folder_terminal then return "terminal" end
  if vim.bo[buf].buftype == "terminal" then return "terminal" end
  if vim.bo[buf].buftype ~= "" then return "utility" end
  return "editor"
end

local function role_budget(role)
  if role == "explorer" then
    return { min = SIDEBAR_MIN, preferred = sidebar_preferred(), flex = false }
  end
  if role == "workbench" then
    return { min = SIDEBAR_MIN, preferred = workbench_preferred(), flex = false }
  end
  if role == "agent" then
    return { min = AGENT_MIN, preferred = AGENT_PREFERRED, flex = false }
  end
  if role == "editor" then
    return { min = EDITOR_MIN, preferred = EDITOR_MIN, flex = true, weight = 3 }
  end
  if role == "terminal" then
    return { min = 20, preferred = 20, flex = true, weight = 1 }
  end
  return { min = 20, preferred = 30, flex = true, weight = 1 }
end

local function leaves(node)
  if node[1] == "leaf" then return { node[2] } end
  local wins = {}
  for _, child in ipairs(node[2]) do
    vim.list_extend(wins, leaves(child))
  end
  return wins
end

local function node_role(node)
  local counts = {}
  for _, win in ipairs(leaves(node)) do
    local role = classify(win)
    if role and role ~= "ui" then
      counts[role] = (counts[role] or 0) + 1
    end
  end
  if counts.agent then return "agent" end
  if counts.explorer then return "explorer" end
  if counts.workbench then return "workbench" end
  if counts.editor then return "editor" end
  if counts.terminal then return "terminal" end
  if next(counts) then return "utility" end
  return nil
end

local function node_width(node)
  if node[1] == "leaf" then
    return api.nvim_win_is_valid(node[2]) and api.nvim_win_get_width(node[2]) or 0
  end
  if node[1] == "col" then
    return node_width(node[2][1])
  end
  local total = 0
  for _, child in ipairs(node[2]) do
    total = total + node_width(child)
  end
  return total
end

local function set_node_width(node, width)
  local win = leaves(node)[1]
  if win and api.nvim_win_is_valid(win) then
    pcall(api.nvim_win_set_width, win, math.max(1, math.floor(width)))
  end
end

-- Shrink later slots first so the agent (usually rightmost fixed panel) keeps size longer.
local function shrink(widths, budgets, order, amount)
  for i = #order, 1, -1 do
    if amount <= 0 then break end
    local idx = order[i]
    local cut = math.min(amount, widths[idx] - budgets[idx].min)
    widths[idx] = widths[idx] - cut
    amount = amount - cut
  end
  return amount
end

local function allocate(budgets, available)
  local n = #budgets
  if n == 0 then return {} end

  local widths, fixed, flex = {}, {}, {}
  local min_total, preferred_fixed, flex_min, flex_weight = 0, 0, 0, 0
  for i, budget in ipairs(budgets) do
    min_total = min_total + budget.min
    if budget.flex then
      flex[#flex + 1] = i
      flex_min = flex_min + budget.min
      flex_weight = flex_weight + (budget.weight or 1)
      widths[i] = budget.min
    else
      fixed[#fixed + 1] = i
      widths[i] = math.max(budget.min, budget.preferred)
      preferred_fixed = preferred_fixed + widths[i]
    end
  end

  if min_total >= available then
    local used = 0
    for i, budget in ipairs(budgets) do
      widths[i] = i == n and math.max(1, available - used) or budget.min
      used = used + widths[i]
    end
    return widths
  end

  local room_for_fixed = available - flex_min
  if preferred_fixed > room_for_fixed then
    shrink(widths, budgets, fixed, preferred_fixed - room_for_fixed)
    preferred_fixed = 0
    for _, idx in ipairs(fixed) do preferred_fixed = preferred_fixed + widths[idx] end
  end

  local leftover = available - preferred_fixed
  if #flex == 0 then
    if leftover > 0 and #fixed > 0 then
      widths[fixed[#fixed]] = widths[fixed[#fixed]] + leftover
    end
    return widths
  end

  local assigned, used_weight = 0, 0
  for i, idx in ipairs(flex) do
    local weight = budgets[idx].weight or 1
    used_weight = used_weight + weight
    local share = i == #flex and (leftover - assigned)
      or math.floor(leftover * used_weight / flex_weight) - assigned
    widths[idx] = math.max(budgets[idx].min, share)
    assigned = assigned + widths[idx]
  end

  if assigned > leftover then
    shrink(widths, budgets, flex, assigned - leftover)
  elseif assigned < leftover then
    widths[flex[#flex]] = widths[flex[#flex]] + (leftover - assigned)
  end
  return widths
end

local function balance_row(node)
  local children = {}
  for _, child in ipairs(node[2]) do
    if node_role(child) then children[#children + 1] = child end
  end
  if #children < 2 then return end

  local budgets = {}
  local current = 0
  for i, child in ipairs(children) do
    budgets[i] = role_budget(node_role(child))
    current = current + node_width(child)
  end

  -- Separators between N side-by-side windows consume N-1 columns.
  local available = current - (#children - 1)
  if available < #children then return end

  local widths = allocate(budgets, available)

  -- Resize fixed panels first so flex columns absorb the change.
  for i, child in ipairs(children) do
    if not budgets[i].flex and node_width(child) ~= widths[i] then
      set_node_width(child, widths[i])
    end
  end

  local flex = {}
  for i, budget in ipairs(budgets) do
    if budget.flex then flex[#flex + 1] = i end
  end
  for j = 1, #flex - 1 do
    local i = flex[j]
    if node_width(children[i]) ~= widths[i] then
      set_node_width(children[i], widths[i])
    end
  end
end

local function walk(node)
  if type(node) ~= "table" or not node[1] then return end
  if node[1] == "row" then
    balance_row(node)
    for _, child in ipairs(node[2]) do walk(child) end
  elseif node[1] == "col" then
    for _, child in ipairs(node[2]) do walk(child) end
  end
end

local function balance()
  if applying or vim.t.maximizer_sizes then return end
  applying = true
  local ok, err = pcall(function()
    walk(vim.fn.winlayout())
  end)
  applying = false
  if not ok then
    vim.notify("window layout: " .. tostring(err), vim.log.levels.WARN)
  end
end

local function schedule()
  if pending or applying then return end
  pending = true
  vim.schedule(function()
    pending = false
    vim.defer_fn(function()
      if not applying then balance() end
    end, 40)
  end)
end

vim.opt.equalalways = false
vim.opt.winminwidth = 10

local group = api.nvim_create_augroup("MehrshadWindowLayout", { clear = true })
api.nvim_create_autocmd({ "WinNew", "WinClosed", "VimResized", "TabEnter" }, {
  group = group,
  callback = schedule,
})
-- WinResized fires for manual drags too; only re-assert when a panel dropped below its min.
api.nvim_create_autocmd("WinResized", {
  group = group,
  callback = function()
    if applying then return end
    for _, win in ipairs(vim.v.event.windows or {}) do
      if api.nvim_win_is_valid(win) then
        local role = classify(win)
        if role and role ~= "ui" then
          local budget = role_budget(role)
          if api.nvim_win_get_width(win) < budget.min then
            schedule()
            return
          end
        end
      end
    end
  end,
})
