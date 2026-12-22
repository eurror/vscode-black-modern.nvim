--- `:BlackModern` subcommands.
local BlackModern = require('black-modern')
local Palettes = require('black-modern.palettes')

local M = {}

---@type table<string, string[]> Effect options switched by each target.
local TARGETS = {
  effects = { 'glow', 'gradient' },
  glow = { 'glow' },
  gradient = { 'gradient' },
}

---@param map table<string, any>
---@return string[]
local function sorted_keys(map)
  local keys = vim.tbl_keys(map)
  table.sort(keys)
  return keys
end

---@param next_state fun(active: boolean): boolean Receives whether any targeted effect is on.
---@return fun(target?: string)
local function switch(next_state)
  return function(target)
    local options = TARGETS[target or 'effects']
    if not options then
      error(('black-modern: expected one of %s'):format(table.concat(sorted_keys(TARGETS), ', ')), 0)
    end
    local effects = BlackModern.config().effects
    local active = vim.iter(options):any(function(option)
      return effects[option]
    end)
    local patch = {}
    for _, option in ipairs(options) do
      patch[option] = next_state(active)
    end
    BlackModern.set_effects(patch)
  end
end

---@type table<string, fun(argument?: string)>
local actions = {
  enable = switch(function()
    return true
  end),
  disable = switch(function()
    return false
  end),
  toggle = switch(function(active)
    return not active
  end),
  preset = function(id)
    local ids = Palettes.preset_ids()
    if not vim.list_contains(ids, id) then
      error(('black-modern: preset must be one of %s'):format(table.concat(ids, ', ')), 0)
    end
    BlackModern.set_effects({ preset = id })
  end,
}

---@param fargs string[]
function M.run(fargs)
  local action = actions[fargs[1]]
  if not action then
    local expected = table.concat(sorted_keys(actions), ', ')
    error(('black-modern: unknown subcommand %q, expected %s'):format(tostring(fargs[1]), expected), 0)
  end
  action(fargs[2])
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
    candidates = sorted_keys(actions)
  elseif position == 2 then
    candidates = words[1] == 'preset' and Palettes.preset_ids() or sorted_keys(TARGETS)
  end
  return vim.tbl_filter(function(candidate)
    return vim.startswith(candidate, arg_lead)
  end, candidates)
end

return M
