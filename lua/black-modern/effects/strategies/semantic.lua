local ByColor = require('black-modern.effects.strategies.by_color')
local Color = require('black-modern.color')

local M = {}

---@param palette BlackModern.Palette
---@param effects BlackModern.EffectsConfig
---@param factory BlackModern.StyleFactory
---@return BlackModern.Strategy?
function M.create(palette, effects, factory)
  if not effects.glow and not effects.gradient then
    return nil
  end
  local fx = palette.effects --[[@as BlackModern.SemanticEffects]]
  local strategy = ByColor.new(true)
  for name, def in pairs(fx.styles) do
    local glow = effects.glow and def.glow or nil
    local style = factory:create({
      stops = effects.gradient and def.stops and vim.tbl_map(Color.parse, def.stops) or nil,
      glow = glow and Color.parse(glow[1]),
      alpha = glow and glow[2] / 255,
      radius = def.radius,
    })
    if name == 'error' then
      strategy:set_error(style)
    end
    if def.color then
      strategy:set_role(palette, def.color, style)
    end
  end
  return strategy
end

return M
