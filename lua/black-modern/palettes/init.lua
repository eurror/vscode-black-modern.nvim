--- Palette registry. A palette is pure data: UI colors, syntax roles, font styles and,
--- optionally, the glow/gradient effect definitions of its color scheme.

---@class BlackModern.Palette
---@field name string Colorscheme name.
---@field ui table<string, string>
---@field syntax table<string, string>
---@field diag table<string, string>
---@field git table<string, string>
---@field styles? table<string, vim.api.keyset.highlight> Font styles per syntax role.
---@field effects? BlackModern.ThemeEffects Derived from the syntax colors when omitted.

---@class BlackModern.ThemeEffects
---@field styles table<string, BlackModern.EffectStyle> Style per syntax or diagnostic role.
---@field error? BlackModern.EffectStyle Style of text with an error; warnings then suppress effects.

---@class BlackModern.EffectStyle
---@field stops? string[] Gradient stops.
---@field glow? integer Glow alpha (0..255); the glow takes the role color.
---@field radius? integer Glow radius in pixels, `effects.glow_radius` by default.
---@field preset? string Id that selects this gradient alone.

local M = {}

--- Preset id that enables every gradient at once.
M.ALL_PRESETS = 'christmas'

local MODULES = {
  ['vscode-black'] = 'black-modern.palettes.vscode_black',
  ['christmas-night'] = 'black-modern.palettes.christmas_night',
  ['rainy-noir'] = 'black-modern.palettes.rainy_noir',
  ['neon-overdrive'] = 'black-modern.palettes.neon_overdrive',
}

--- Colorscheme names provided by this plugin.
---@return string[]
function M.names()
  local names = vim.tbl_keys(MODULES)
  table.sort(names)
  return names
end

---@param name? string
---@return BlackModern.Palette?
function M.get(name)
  local module = name and MODULES[name]
  return module and require(module) or nil
end

--- Values of `effects.preset`.
---@return string[]
function M.preset_ids()
  local ids = { M.ALL_PRESETS }
  for _, style in pairs(M.get('christmas-night').effects.styles) do
    ids[#ids + 1] = style.preset
  end
  table.sort(ids)
  return ids
end

return M
