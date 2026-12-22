--- User configuration: defaults, merging and normalization.
local M = {}

---@class BlackModern.EffectsConfig
---@field enabled boolean Global switch for glow and gradient effects.
---@field glow boolean Glow behind text.
---@field gradient boolean Per-character text gradient.
---@field all_schemes boolean Apply hue-shift effects to every color scheme.
---@field glow_radius integer Glow radius in pixels for Christmas Night and other schemes (1..24).
---@field glow_opacity integer Glow opacity in percent for other schemes (0..100).
---@field hue_shift integer Gradient hue shift in degrees for other schemes (-180..180).
---@field preset string Christmas Night gradient preset id.
---@field glow_intensity number How strongly glow tints cell backgrounds (0..1).
---@field cell_width number Assumed terminal cell width in pixels, converts glow radius to cells.
---@field gradient_steps integer Number of quantized gradient colors per style (2..64).
---@field max_columns integer Lines longer than this many bytes are left without effects.

---@class BlackModern.Config
---@field effects BlackModern.EffectsConfig
---@field on_highlights? fun(groups: table<string, vim.api.keyset.highlight>, palette: BlackModern.Palette)

---@type BlackModern.Config
M.defaults = {
  effects = {
    enabled = true,
    glow = true,
    gradient = true,
    all_schemes = false,
    glow_radius = 6,
    glow_opacity = 60,
    hue_shift = 45,
    preset = "christmas",
    glow_intensity = 0.5,
    cell_width = 9,
    gradient_steps = 32,
    max_columns = 1024,
  },
  on_highlights = nil,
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

local function clamp(value, default, range)
  if type(value) ~= "number" or value ~= value then
    return default
  end
  value = math.min(math.max(value, range[1]), range[2])
  return range.integer and math.floor(value + 0.5) or value
end

--- Returns a normalized copy: unknown types fall back to defaults, numbers are clamped.
---@param config table
---@return BlackModern.Config
function M.normalize(config)
  local result = vim.deepcopy(config)
  local effects = type(result.effects) == "table" and result.effects or {}
  local defaults = M.defaults.effects
  result.effects = effects
  for key, default in pairs(defaults) do
    local range = RANGES[key]
    if range then
      effects[key] = clamp(effects[key], default, range)
    elseif type(effects[key]) ~= type(default) then
      effects[key] = default
    end
  end
  if result.on_highlights ~= nil and type(result.on_highlights) ~= "function" then
    result.on_highlights = nil
  end
  return result
end

--- Merges user options over the defaults.
---@param opts? table
---@return BlackModern.Config
function M.new(opts)
  return M.normalize(vim.tbl_deep_extend("force", M.defaults, opts or {}))
end

return M
