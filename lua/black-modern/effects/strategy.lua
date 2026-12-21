--- Strategies map a character's foreground color (and diagnostic severity) to a style.
local Color = require('black-modern.color')

local M = {}

--- Diagnostic kinds as stored per column; a higher kind wins on overlap.
M.NONE, M.WARNING, M.ERROR = 0, 1, 2

---@class BlackModern.Strategy
---@field diagnostics boolean Whether styles depend on diagnostics.
---@field style_for fun(self: BlackModern.Strategy, rgb: integer, diag: integer): BlackModern.Style?

---@param stops? string[]
---@return integer[]?
local function parse_all(stops)
  return stops and vim.tbl_map(Color.parse, stops) or nil
end

--- Glow follows the first gradient stop while the gradient is drawn (IntelliJ `alignGlow`).
---@param glow? integer
---@param stops? integer[]
---@return integer?
local function aligned(glow, stops)
  return glow and stops and stops[1] or glow
end

--- Fixed styles keyed by syntax color; used by Rainy Noir, Neon Overdrive and Christmas Night.
---@class BlackModern.SemanticStrategy : BlackModern.Strategy
---@field private by_color table<integer, BlackModern.Style>
---@field private error_style? BlackModern.Style
local Semantic = {}
Semantic.__index = Semantic

---@param by_color table<integer, BlackModern.Style>
---@param error_style? BlackModern.Style Style for error diagnostics; nil ignores diagnostics.
---@param diagnostics boolean
---@return BlackModern.SemanticStrategy
function Semantic.new(by_color, error_style, diagnostics)
  return setmetatable({ by_color = by_color, error_style = error_style, diagnostics = diagnostics }, Semantic)
end

--- Errors take the error style; warnings suppress effects.
function Semantic:style_for(rgb, diag)
  if diag == M.ERROR then
    return self.error_style
  elseif diag == M.WARNING then
    return nil
  end
  return self.by_color[rgb]
end

--- Derived styles for any color: a hue-shifted gradient and a glow in the text color.
---@class BlackModern.HueShiftStrategy : BlackModern.Strategy
---@field private factory BlackModern.StyleFactory
---@field private spec { degrees: integer, gradient: boolean, glow: boolean, alpha: number, radius: number }
---@field private cache table<integer, BlackModern.Style|false>
local HueShift = {}
HueShift.__index = HueShift

function HueShift:style_for(rgb)
  local style = self.cache[rgb]
  if style == nil then
    local spec = self.spec
    local target = Color.shift_hue(rgb, spec.degrees)
    style = self.factory:create({
      stops = spec.gradient and target ~= rgb and { rgb, target } or nil,
      glow = spec.glow and rgb or nil,
      alpha = spec.alpha,
      radius = spec.radius,
    }) or false
    self.cache[rgb] = style
  end
  return style or nil
end

---@class BlackModern.StrategyOptions
---@field factory BlackModern.StyleFactory
---@field effects BlackModern.EffectsConfig
---@field glow boolean Glow is active.
---@field gradient boolean Gradient is active.

---@param palette BlackModern.Palette
---@param role string
---@return integer
local function role_color(palette, role)
  return Color.parse(palette.syntax[role] or palette.diag[role])
end

---@param palette BlackModern.Palette
---@param opts BlackModern.StrategyOptions
---@return BlackModern.Strategy
function M.semantic(palette, opts)
  local fx = palette.effects --[[@as BlackModern.SemanticEffects]]
  local by_color, error_style = {}, nil
  for name, def in pairs(fx.styles) do
    local stops = opts.gradient and parse_all(def.stops) or nil
    local glow = opts.glow and def.glow and Color.parse(def.glow[1]) or nil
    local style = opts.factory:create({
      stops = stops,
      glow = aligned(glow, stops),
      alpha = def.glow and def.glow[2] / 255,
      radius = def.radius,
    })
    if name == 'error' then
      error_style = style
    end
    if def.color and style then
      by_color[role_color(palette, def.color)] = style
    end
  end
  return Semantic.new(by_color, error_style, true)
end

---@param palette BlackModern.Palette
---@param opts BlackModern.StrategyOptions
---@return BlackModern.Strategy
function M.preset(palette, opts)
  local fx = palette.effects --[[@as BlackModern.PresetEffects]]
  local selected = opts.effects.preset
  local known = selected == fx.default
  for _, preset in ipairs(fx.presets) do
    known = known or preset.id == selected
  end
  if not known then
    selected = fx.default
  end

  local stops_by_role = {}
  for _, preset in ipairs(fx.presets) do
    if opts.gradient and (selected == fx.default or selected == preset.id) then
      stops_by_role[preset.role] = parse_all(preset.stops)
    end
  end
  local roles = vim.tbl_extend('keep', {}, stops_by_role, opts.glow and fx.glow or {})

  local by_color = {}
  for role in pairs(roles) do
    local stops, alpha = stops_by_role[role], opts.glow and fx.glow[role] or nil
    local color = role_color(palette, role)
    by_color[color] = opts.factory:create({
      stops = stops,
      glow = alpha and aligned(color, stops) or nil,
      alpha = alpha and alpha / 255,
      radius = opts.effects.glow_radius,
    })
  end
  return Semantic.new(by_color, nil, false)
end

---@param opts BlackModern.StrategyOptions
---@return BlackModern.Strategy
function M.hue_shift(opts)
  return setmetatable({
    diagnostics = false,
    factory = opts.factory,
    cache = {},
    spec = {
      degrees = opts.effects.hue_shift,
      gradient = opts.gradient,
      glow = opts.glow,
      alpha = opts.effects.glow_opacity / 100,
      radius = opts.effects.glow_radius,
    },
  }, HueShift)
end

return M
