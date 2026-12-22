--- `:BlackModern` subcommands.
local BlackModern = require('black-modern')
local Palettes = require('black-modern.palettes')
local Preset = require('black-modern.effects.strategies.preset')

local M = {}

local SWITCHES = { 'effects', 'glow', 'gradient' }
local KEYS = { effects = 'enabled', glow = 'glow', gradient = 'gradient' }

---@return string[]
local function preset_ids()
  return Preset.ids(Palettes.get('christmas-night').effects --[[@as BlackModern.PresetEffects]])
end

---@type table<string, fun(args: string[])>
local actions = {}

for _, action in ipairs({ 'enable', 'disable', 'toggle' }) do
  actions[action] = function(args)
    local key = KEYS[args[1] or 'effects']
    if not key then
      error(('black-modern: expected one of %s'):format(table.concat(SWITCHES, ', ')), 0)
    end
    local current = BlackModern.config().effects[key]
    local value = action == 'enable' or (action == 'toggle' and not current)
    BlackModern.set_effects({ [key] = value })
  end
end

function actions.preset(args)
  local ids = preset_ids()
  if not vim.tbl_contains(ids, args[1]) then
    error(('black-modern: preset must be one of %s'):format(table.concat(ids, ', ')), 0)
  end
  BlackModern.set_effects({ preset = args[1] })
end

---@return string[]
local function action_names()
  local names = vim.tbl_keys(actions)
  table.sort(names)
  return names
end

---@param fargs string[]
function M.run(fargs)
  local action = actions[fargs[1]]
  if not action then
    error(
      ('black-modern: unknown subcommand %q, expected %s'):format(
        tostring(fargs[1]),
        table.concat(action_names(), ', ')
      ),
      0
    )
  end
  action(vim.list_slice(fargs, 2))
end

---@param arg_lead string
---@param line string
---@return string[]
function M.complete(arg_lead, line)
  local arguments = line:match('^.*%u%a*%s+(.*)$') or ''
  local words = vim.split(arguments, '%s+', { trimempty = true })
  local position = #words + (arg_lead == '' and 1 or 0)
  local candidates = {}
  if position == 1 then
    candidates = action_names()
  elseif position == 2 then
    candidates = words[1] == 'preset' and preset_ids() or SWITCHES
  end
  return vim.tbl_filter(function(candidate)
    return vim.startswith(candidate, arg_lead)
  end, candidates)
end

return M
