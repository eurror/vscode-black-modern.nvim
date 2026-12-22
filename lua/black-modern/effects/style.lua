--- Precomputed rendering data for one effect: quantized gradient colors and glow tints
--- by distance from the glowing text.
local Color = require('black-modern.color')

--- Glow falloff below which halo cells are not drawn.
local MIN_FALLOFF = 0.05

---@class BlackModern.StyleSpec
---@field stops? integer[] Gradient stops; nil disables the gradient.
---@field glow? integer Glow color; nil disables the glow.
---@field alpha? number Glow opacity (0..1).
---@field radius? number Glow radius in pixels.

---@class BlackModern.Style
---@field gradient_hl? integer[] Highlight id per gradient level (1-based).
---@field glow_hl? integer[] Highlight id by halo distance: [1] behind text, [k + 1] k cells away.

---@class BlackModern.StyleFactory
---@field private swatches BlackModern.Swatches
---@field private bg integer Editor background the glow is composited over.
---@field steps integer
---@field private intensity number
---@field private cell_width number
local StyleFactory = {}
StyleFactory.__index = StyleFactory

---@param swatches BlackModern.Swatches
---@param bg integer
---@param effects BlackModern.EffectsConfig
---@return BlackModern.StyleFactory
function StyleFactory.new(swatches, bg, effects)
  return setmetatable({
    swatches = swatches,
    bg = bg,
    steps = effects.gradient_steps,
    intensity = effects.glow_intensity,
    cell_width = effects.cell_width,
  }, StyleFactory)
end

--- Gaussian glow (sigma = radius / 2 px, as in the IntelliJ renderer) sampled one cell
--- at a time: exp(-d^2 / (2 * sigma^2)) with d = k * cell_width.
---@param k integer
---@param radius number
---@return number
function StyleFactory:falloff(k, radius)
  local d = k * self.cell_width / radius
  return math.exp(-2 * d * d)
end

---@param spec BlackModern.StyleSpec
---@return BlackModern.Style?
function StyleFactory:create(spec)
  local style = {}
  if spec.stops then
    style.gradient_hl = {}
    for level = 1, self.steps do
      local rgb = Color.sample(spec.stops, (level - 1) / (self.steps - 1))
      style.gradient_hl[level] = self.swatches:get('fg', rgb)
    end
  end
  -- Glow follows the first gradient stop while the gradient is drawn (IntelliJ `alignGlow`).
  local glow = spec.glow and spec.stops and spec.stops[1] or spec.glow
  local strength = (spec.alpha or 0) * self.intensity
  if glow and strength > 0 and (spec.radius or 0) > 0 then
    style.glow_hl = {}
    local k, falloff = 0, 1
    while k == 0 or falloff >= MIN_FALLOFF do
      local tint = Color.blend(glow, self.bg, strength * falloff)
      style.glow_hl[k + 1] = self.swatches:get('bg', tint)
      k = k + 1
      falloff = self:falloff(k, spec.radius)
    end
  end
  return (style.gradient_hl or style.glow_hl) and style or nil
end

return StyleFactory
