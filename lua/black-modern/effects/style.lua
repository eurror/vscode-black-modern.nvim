--- Precomputed rendering data for one effect: quantized gradient colors and glow tints
--- by distance from the glowing text.
local Color = require('black-modern.color')
local swatch = require('black-modern.effects.swatch')

--- Glow falloff below which halo cells are not drawn.
local MIN_FALLOFF = 0.05

---@class BlackModern.StyleSpec
---@field stops? integer[] Gradient stops; nil disables the gradient.
---@field glow integer Glow color.
---@field alpha number Glow opacity (0..1); 0 disables the glow.
---@field radius number Glow radius in pixels.

---@class BlackModern.Style
---@field gradient_hl? integer[] Highlight id per gradient level (1-based).
---@field glow_hl? integer[] Highlight id by halo distance: [1] behind text, [k + 1] k cells away.

local M = {}

---@param stops integer[]
---@param steps integer
---@return integer[]
local function gradient(stops, steps)
  local ids = {}
  for level = 1, steps do
    ids[level] = swatch('fg', Color.sample(stops, (level - 1) / (steps - 1)))
  end
  return ids
end

--- Gaussian glow (sigma = radius / 2 px, as in the IntelliJ renderer) sampled one cell
--- at a time: exp(-d^2 / (2 * sigma^2)) with d = k * cell_width.
---@param color integer
---@param bg integer
---@param strength number
---@param cell number Cell width relative to the glow radius.
---@return integer[]
local function glow(color, bg, strength, cell)
  local ids = {}
  local k, falloff = 0, 1
  while falloff >= MIN_FALLOFF do
    ids[k + 1] = swatch('bg', Color.mix(bg, color, strength * falloff))
    k = k + 1
    falloff = math.exp(-2 * (k * cell) ^ 2)
  end
  return ids
end

---@param spec BlackModern.StyleSpec
---@param bg integer Editor background the glow is composited over.
---@param effects BlackModern.EffectsConfig
---@return BlackModern.Style? style nil when the enabled effects draw nothing.
function M.new(spec, bg, effects)
  local stops = effects.gradient and spec.stops or nil
  local strength = effects.glow and spec.alpha * effects.glow_intensity or 0
  if not stops and strength == 0 then
    return nil
  end
  local style = {}
  if stops then
    style.gradient_hl = gradient(stops, effects.gradient_steps)
  end
  if strength > 0 then
    -- Glow follows the first gradient stop while the gradient is drawn (IntelliJ `alignGlow`).
    local color = stops and stops[1] or spec.glow
    style.glow_hl = glow(color, bg, strength, effects.cell_width / spec.radius)
  end
  return style
end

return M
