local Color = require('black-modern.color')
local Kind = require('black-modern.effects.kind')

--- Fixed styles keyed by syntax color; used by Rainy Noir, Neon Overdrive and Christmas Night.
---@class BlackModern.ByColorStrategy : BlackModern.Strategy
---@field private by_color table<integer, BlackModern.Style>
---@field private error_style? BlackModern.Style
local ByColor = {}
ByColor.__index = ByColor

---@param diagnostics boolean
---@return BlackModern.ByColorStrategy
function ByColor.new(diagnostics)
  return setmetatable({ by_color = {}, diagnostics = diagnostics }, ByColor)
end

---@param palette BlackModern.Palette
---@param role string
---@param style? BlackModern.Style
function ByColor:set_role(palette, role, style)
  self.by_color[Color.parse(palette.syntax[role] or palette.diag[role])] = style
end

---@param style? BlackModern.Style
function ByColor:set_error(style)
  self.error_style = style
end

--- Errors take the error style; warnings suppress effects.
---@param rgb integer
---@param kind BlackModern.Kind
---@return BlackModern.Style?
function ByColor:style_for(rgb, kind)
  if kind == Kind.ERROR then
    return self.error_style
  elseif kind == Kind.WARNING then
    return nil
  end
  return self.by_color[rgb]
end

return ByColor
