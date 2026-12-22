--- Strategies map a character's foreground color (and diagnostic severity) to a style.

---@class BlackModern.Strategy
---@field diagnostics boolean Whether styles depend on diagnostics.
---@field style_for fun(self: BlackModern.Strategy, rgb: integer, kind: BlackModern.Kind): BlackModern.Style?

---@class BlackModern.StrategyModule
---@field create fun(palette?: BlackModern.Palette, effects: BlackModern.EffectsConfig, factory: BlackModern.StyleFactory): BlackModern.Strategy?

local M = {}

local BY_KIND = {
  semantic = 'black-modern.effects.strategies.semantic',
  preset = 'black-modern.effects.strategies.preset',
}
local FALLBACK = 'black-modern.effects.strategies.hue_shift'

---@param palette? BlackModern.Palette
---@param effects BlackModern.EffectsConfig
---@return BlackModern.StrategyModule?
function M.select(palette, effects)
  if palette and palette.effects then
    return require(BY_KIND[palette.effects.kind])
  end
  return effects.all_schemes and require(FALLBACK) or nil
end

return M
