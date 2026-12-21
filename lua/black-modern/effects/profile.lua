--- Decides which effects apply to the current colorscheme (IntelliJ `RenderProfile`).
local Palettes = require('black-modern.palettes')
local StyleFactory = require('black-modern.effects.style')
local Strategy = require('black-modern.effects.strategy')

---@class BlackModern.Profile
---@field strategy BlackModern.Strategy
---@field normal_fg integer Color of text without a syntax color.
---@field steps integer Gradient levels per style.
---@field max_columns integer

local M = {}

---@param name string
---@return vim.api.keyset.get_hl_info
local function hl(name)
  return vim.api.nvim_get_hl(0, { name = name, link = false })
end

--- Returns nil when no effect is active, so rendering can be skipped entirely.
---@param colors_name? string
---@param effects BlackModern.EffectsConfig
---@param swatches BlackModern.Swatches
---@return BlackModern.Profile?
function M.resolve(colors_name, effects, swatches)
  if not effects.enabled then
    return nil
  end
  local palette = Palettes.get(colors_name)
  local fx = palette and palette.effects
  if not fx and not effects.all_schemes then
    return nil
  end
  local semantic = fx ~= nil and fx.kind == 'semantic'
  local glow = effects.glow and (semantic or effects.glow_opacity > 0)
  local gradient = effects.gradient and (fx ~= nil or effects.hue_shift ~= 0)
  if not glow and not gradient then
    return nil
  end

  local normal = hl('Normal')
  ---@type BlackModern.StrategyOptions
  local opts = {
    factory = StyleFactory.new(swatches, normal.bg or 0, effects),
    effects = effects,
    glow = glow,
    gradient = gradient,
  }
  local strategy
  if semantic then
    strategy = Strategy.semantic(palette --[[@as BlackModern.Palette]], opts)
  elseif fx then
    strategy = Strategy.preset(palette --[[@as BlackModern.Palette]], opts)
  else
    strategy = Strategy.hue_shift(opts)
  end
  return {
    strategy = strategy,
    normal_fg = normal.fg or 0xFFFFFF,
    steps = effects.gradient_steps,
    max_columns = effects.max_columns,
  }
end

return M
