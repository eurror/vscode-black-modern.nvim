--- User configuration: defaults, merging and normalization.
local M = {}

---@class BlackModern.EffectsConfig
---@field glow boolean Glow behind text.
---@field gradient boolean Per-character text gradient.
---@field glow_radius integer Glow radius in pixels where the theme sets none (1..24).
---@field glow_opacity integer Glow opacity in percent for themes without own effects (0..100).
---@field hue_shift integer Gradient hue shift in degrees for themes without own effects (-180..180).
---@field preset string Christmas Night gradient preset id.
---@field glow_intensity number How strongly glow tints cell backgrounds (0..1).
---@field cell_width number Assumed terminal cell width in pixels, converts glow radius to cells.
---@field gradient_steps integer Number of quantized gradient colors per style (2..64).
---@field max_columns integer Lines longer than this many bytes are left without effects.

---@class BlackModern.Config
---@field effects BlackModern.EffectsConfig
---@field on_highlights? fun(groups: table<string, vim.api.keyset.highlight>, palette: BlackModern.Palette)

---@type BlackModern.EffectsConfig
local DEFAULTS = {
  glow = false,
  gradient = false,
  glow_radius = 6,
  glow_opacity = 60,
  hue_shift = 45,
  preset = 'christmas',
  glow_intensity = 0.5,
  cell_width = 9,
  gradient_steps = 32,
  max_columns = 1024,
}

---@type table<string, { [1]: number, [2]: number, integer: boolean? }>
local RANGES = {
  glow_radius = { 1, 24, integer = true },
  glow_opacity = { 0, 100, integer = true },
  hue_shift = { -180, 180, integer = true },
  glow_intensity = { 0, 1 },
  cell_width = { 1, 64 },
  gradient_steps = { 2, 64, integer = true },
  max_columns = { 1, math.huge, integer = true },
}

local function normalize(value, default, range)
  if type(value) ~= type(default) or value ~= value then
    return default
  end
  if not range then
    return value
  end
  value = math.min(math.max(value, range[1]), range[2])
  return range.integer and math.floor(value + 0.5) or value
end

--- Merges user options over the defaults: wrong types fall back to defaults, numbers are
--- clamped and unknown effect options are dropped.
---@param opts? table
---@return BlackModern.Config
function M.new(opts)
  opts = opts or {}
  local given = type(opts.effects) == 'table' and opts.effects or {}
  local effects = {}
  for key, default in pairs(DEFAULTS) do
    effects[key] = normalize(given[key], default, RANGES[key])
  end
  return {
    effects = effects,
    on_highlights = type(opts.on_highlights) == 'function' and opts.on_highlights or nil,
  }
end

return M
