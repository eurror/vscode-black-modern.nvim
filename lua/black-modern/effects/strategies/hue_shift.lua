local Color = require('black-modern.color')

--- Derived styles for any color: a hue-shifted gradient and a glow in the text color.
---@class BlackModern.HueShiftStrategy : BlackModern.Strategy
---@field private factory BlackModern.StyleFactory
---@field private effects BlackModern.EffectsConfig
---@field private cache table<integer, BlackModern.Style|false>
local HueShift = {}
HueShift.__index = HueShift

---@param _ BlackModern.Palette?
---@param effects BlackModern.EffectsConfig
---@param factory BlackModern.StyleFactory
---@return BlackModern.Strategy?
function HueShift.create(_, effects, factory)
  local glow = effects.glow and effects.glow_opacity > 0
  local gradient = effects.gradient and effects.hue_shift ~= 0
  if not glow and not gradient then
    return nil
  end
  return setmetatable({ diagnostics = false, factory = factory, effects = effects, cache = {} }, HueShift)
end

---@param rgb integer
---@return BlackModern.Style?
function HueShift:style_for(rgb)
  local style = self.cache[rgb]
  if style == nil then
    local effects = self.effects
    local target = effects.gradient and Color.shift_hue(rgb, effects.hue_shift) or rgb
    style = self.factory:create({
      stops = target ~= rgb and { rgb, target } or nil,
      glow = effects.glow and rgb or nil,
      alpha = effects.glow_opacity / 100,
      radius = effects.glow_radius,
    }) or false
    self.cache[rgb] = style
  end
  return style or nil
end

return HueShift
