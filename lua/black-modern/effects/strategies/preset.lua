local ByColor = require('black-modern.effects.strategies.by_color')
local Color = require('black-modern.color')

local M = {}

---@param fx BlackModern.PresetEffects
---@return string[] ids The default one first.
function M.ids(fx)
  local ids = { fx.default }
  for _, preset in ipairs(fx.presets) do
    ids[#ids + 1] = preset.id
  end
  return ids
end

---@param fx BlackModern.PresetEffects
---@param requested string
---@return table<string, integer[]> stops Gradient stops per syntax role.
local function selected_stops(fx, requested)
  local selected = vim.tbl_contains(M.ids(fx), requested) and requested or fx.default
  local stops = {}
  for _, preset in ipairs(fx.presets) do
    if selected == fx.default or selected == preset.id then
      stops[preset.role] = vim.tbl_map(Color.parse, preset.stops)
    end
  end
  return stops
end

---@param palette BlackModern.Palette
---@param effects BlackModern.EffectsConfig
---@param factory BlackModern.StyleFactory
---@return BlackModern.Strategy?
function M.create(palette, effects, factory)
  if not effects.glow and not effects.gradient then
    return nil
  end
  local fx = palette.effects --[[@as BlackModern.PresetEffects]]
  local stops = effects.gradient and selected_stops(fx, effects.preset) or {}
  local glow = effects.glow and fx.glow or {}
  local strategy = ByColor.new(false)
  for role in pairs(vim.tbl_extend('keep', {}, stops, glow)) do
    local alpha = glow[role]
    strategy:set_role(
      palette,
      role,
      factory:create({
        stops = stops[role],
        glow = alpha and Color.parse(palette.syntax[role]),
        alpha = alpha and alpha / 255,
        radius = effects.glow_radius,
      })
    )
  end
  return strategy
end

return M
