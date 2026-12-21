--- `:BlackModern` subcommands.
local M = {}

local SWITCHES = { "effects", "glow", "gradient" }
local KEYS = { effects = "enabled", glow = "glow", gradient = "gradient" }

---@type table<string, fun(args: string[])>
local actions = {}

for _, action in ipairs({ "enable", "disable", "toggle" }) do
  actions[action] = function(args)
    local key = KEYS[args[1] or "effects"]
    if not key then
      error(("black-modern: expected one of %s"):format(table.concat(SWITCHES, ", ")), 0)
    end
    local current = require("black-modern").config().effects[key]
    local value = action == "enable" or (action == "toggle" and not current)
    require("black-modern").set_effects({ [key] = value })
  end
end

function actions.preset(args)
  local ids = require("black-modern.palettes").preset_ids()
  if not vim.tbl_contains(ids, args[1]) then
    error(("black-modern: preset must be one of %s"):format(table.concat(ids, ", ")), 0)
  end
  require("black-modern").set_effects({ preset = args[1] })
end

---@param fargs string[]
function M.run(fargs)
  local action = actions[fargs[1]]
  if not action then
    local names = vim.tbl_keys(actions)
    table.sort(names)
    error(
    ("black-modern: unknown subcommand %q, expected %s"):format(tostring(fargs[1]), table.concat(names, ", ")),
    0
    )
  end
  action(vim.list_slice(fargs, 2))
end

---@param arg_lead string
---@param line string
---@return string[]
function M.complete(arg_lead, line)
  local words = vim.split(line, "%s+", { trimempty = true })
  local position = #words - (arg_lead == "" and 0 or 1)
  local candidates = {}
  if position == 1 then
    candidates = vim.tbl_keys(actions)
    table.sort(candidates)
  elseif position == 2 then
    candidates = words[2] == "preset" and require("black-modern.palettes").preset_ids() or SWITCHES
  end
  return vim.tbl_filter(function(candidate)
    return vim.startswith(candidate, arg_lead)
  end, candidates)
end

return M
