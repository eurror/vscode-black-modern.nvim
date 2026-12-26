--- User configuration: defaults, merging and normalization.
local M = {}

---@class BlackModern.EffectsConfig
---@field gradient boolean Per-character text gradient.
---@field hue_shift integer Gradient hue shift in degrees for themes without own effects (-180..180).
---@field preset string Christmas Night gradient preset id.
---@field gradient_steps integer Number of quantized gradient colors per style (2..64).
---@field max_columns integer Lines longer than this many bytes are left without effects.

---@class BlackModern.Config
---@field effects BlackModern.EffectsConfig
---@field on_highlights? fun(groups: table<string, vim.api.keyset.highlight>, palette: BlackModern.Palette)

---@type BlackModern.EffectsConfig
local DEFAULTS = {
  gradient = false,
  hue_shift = 45,
  preset = 'christmas',
  gradient_steps = 32,
  max_columns = 1024,
}

---@type table<string, { [1]: number, [2]: number, integer: boolean? }>
local RANGES = {
  hue_shift = { -180, 180, integer = true },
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
