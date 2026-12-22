--- Maps a character's foreground color and diagnostic kind to a style. Bundled themes
--- define styles per syntax role; for any other theme they are derived from the color.
local Color = require('black-modern.color')
local Kind = require('black-modern.effects.kind')
local Palettes = require('black-modern.palettes')
local Style = require('black-modern.effects.style')

---@class BlackModern.Stylesheet
---@field uses_diagnostics boolean Whether errors and warnings change styles.
---@field private styles table<integer, BlackModern.Style|false> Style per color, false for none.
---@field private error_style? BlackModern.Style
local Stylesheet = {}
Stylesheet.__index = Stylesheet

---@param palette BlackModern.Palette
---@param bg integer
---@param effects BlackModern.EffectsConfig
---@return BlackModern.Stylesheet
local function themed(palette, bg, effects)
  local ids = Palettes.preset_ids()
  local preset = vim.list_contains(ids, effects.preset) and effects.preset or Palettes.ALL_PRESETS

  ---@param role string
  ---@param def BlackModern.EffectStyle
  ---@return integer color
  ---@return BlackModern.Style? style
  local function create(role, def)
    local color = Color.parse(palette.syntax[role] or palette.diag[role])
    local selected = preset == Palettes.ALL_PRESETS or not def.preset or def.preset == preset
    local style = Style.new({
      stops = selected and def.stops and vim.tbl_map(Color.parse, def.stops) or nil,
      glow = color,
      alpha = (def.glow or 0) / 0xFF,
      radius = def.radius or effects.glow_radius,
    }, bg, effects)
    return color, style
  end

  local self = { uses_diagnostics = palette.effects.error ~= nil, styles = {} }
  for role, def in pairs(palette.effects.styles) do
    local color, style = create(role, def)
    self.styles[color] = style
  end
  if self.uses_diagnostics then
    self.error_style = select(2, create('error', palette.effects.error))
  end
  return setmetatable(self, Stylesheet)
end

--- Styles are created on first use: a hue-shifted gradient and a glow in the text color.
---@param bg integer
---@param effects BlackModern.EffectsConfig
---@return BlackModern.Stylesheet
local function derived(bg, effects)
  local styles = setmetatable({}, {
    __index = function(styles, rgb)
      local target = Color.shift_hue(rgb, effects.hue_shift)
      local style = Style.new({
        stops = target ~= rgb and { rgb, target } or nil,
        glow = rgb,
        alpha = effects.glow_opacity / 100,
        radius = effects.glow_radius,
      }, bg, effects) or false
      styles[rgb] = style
      return style
    end,
  })
  return setmetatable({ uses_diagnostics = false, styles = styles }, Stylesheet)
end

--- Highlight groups are wiped by `:highlight clear`: create a new one after |ColorScheme|.
---@param colors_name? string
---@param bg integer
---@param effects BlackModern.EffectsConfig
---@return BlackModern.Stylesheet
function Stylesheet.new(colors_name, bg, effects)
  local palette = Palettes.get(colors_name)
  if palette and palette.effects then
    return themed(palette, bg, effects)
  end
  return derived(bg, effects)
end

--- Where diagnostics count, errors take the error style and warnings suppress effects.
---@param rgb integer
---@param kind BlackModern.Kind
---@return BlackModern.Style?
function Stylesheet:get(rgb, kind)
  if kind == Kind.NONE then
    return self.styles[rgb] or nil
  end
  return kind == Kind.ERROR and self.error_style or nil
end

return Stylesheet
