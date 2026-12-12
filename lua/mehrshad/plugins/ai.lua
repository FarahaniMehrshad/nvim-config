-- AI agent CLIs (Codex, Cursor) in a side panel, with "send selection / file as context".
local agents = { codex = true, cursor = true } -- the only CLIs offered in the panel

local function cli() return require("sidekick.cli") end

return {
  {
    "folke/sidekick.nvim",
    opts = {
      nes = { enabled = false }, -- Copilot "next edit suggestions" not wanted, only the CLIs
      cli = {
        win = {
          layout = "right",
          -- Preferred width; window_layout.lua keeps at least 56 cols when space is tight.
          split = { width = 80 },
        },
        picker = "telescope",
      },
    },
    config = function(_, opts)
      require("sidekick").setup(opts)
      -- sidekick always merges its built-in tool list (claude, gemini, …); keep only the agents above.
      local tools = require("sidekick.config").cli.tools
      for name in pairs(tools) do
        if not agents[name] then tools[name] = nil end
      end
    end,
    keys = {
      { "<leader>aa", function() cli().toggle() end, desc = "Toggle AI agent panel" },
      { "<leader>as", function() cli().select() end, desc = "Pick agent (Codex / Cursor)" },
      { "<leader>ax", function() cli().toggle({ name = "codex", focus = true }) end, desc = "Codex" },
      { "<leader>au", function() cli().toggle({ name = "cursor", focus = true }) end, desc = "Cursor agent" },
      { "<leader>ad", function() cli().close() end, desc = "Close (detach) agent session" },
      { "<leader>av", function() cli().send({ msg = "{selection}" }) end, mode = "x", desc = "Send selection to agent" },
      { "<leader>at", function() cli().send({ msg = "{this}" }) end, mode = { "n", "x" }, desc = "Send this (cursor / selection)" },
      { "<leader>af", function() cli().send({ msg = "{file}" }) end, desc = "Send current file" },
      { "<leader>ap", function() cli().prompt() end, mode = { "n", "x" }, desc = "Prompts (explain, fix, review…)" },
      { "<C-.>", function() cli().focus() end, mode = { "n", "t", "i", "x" }, desc = "Jump between editor and agent" },
    },
  },
}
