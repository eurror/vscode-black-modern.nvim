--- Decides which effects apply to the current colorscheme (IntelliJ `RenderProfile`).
local Palettes = require('black-modern.palettes')
local Strategies = require('black-modern.effects.strategies')
local StyleFactory = require('black-modern.effects.style')
local Swatches = require('black-modern.effects.swatches')

---@class BlackModern.Profile
---@field strategy BlackModern.Strategy
---@field normal_fg integer Color of text without a syntax color.
---@field steps integer Gradient levels per style.
---@field max_columns integer

local M = {}

--- Returns nil when no effect is active, so rendering can be skipped entirely.
---@param colors_name? string
---@param effects BlackModern.EffectsConfig
---@return BlackModern.Profile?
function M.resolve(colors_name, effects)
  if not effects.enabled then
    return nil
  end
  local palette = Palettes.get(colors_name)
  local source = Strategies.select(palette, effects)
  if not source then
    return nil
  end
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  local strategy = source.create(palette, effects, StyleFactory.new(Swatches.new(), normal.bg or 0, effects))
  if not strategy then
    return nil
  end
  return {
    strategy = strategy,
    normal_fg = normal.fg or 0xFFFFFF,
    steps = effects.gradient_steps,
    max_columns = effects.max_columns,
  }
end

return M
