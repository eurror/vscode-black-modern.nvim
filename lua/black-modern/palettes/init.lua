--- Palette registry. A palette is pure data: UI colors, syntax roles, font styles and,
--- optionally, the glow/gradient effect definitions of its color scheme.

---@class BlackModern.Palette
---@field name string Colorscheme name.
---@field ui table<string, string>
---@field syntax table<string, string>
---@field diag table<string, string>
---@field git table<string, string>
---@field styles? table<string, vim.api.keyset.highlight> Font styles per syntax role.
---@field effects? BlackModern.SemanticEffects|BlackModern.PresetEffects

---@class BlackModern.EffectStyle
---@field color? string Syntax/diag role whose color selects this style; omitted for diagnostics-only styles.
---@field stops? string[] Gradient stops.
---@field glow? { [1]: string, [2]: integer } Glow color and alpha (0..255).
---@field radius? integer Glow radius in pixels.

---@class BlackModern.SemanticEffects
---@field kind 'semantic'
---@field styles table<string, BlackModern.EffectStyle> `error` applies to error diagnostics.

---@class BlackModern.Preset
---@field id string
---@field name string
---@field role string Syntax role the preset recolors.
---@field stops string[]

---@class BlackModern.PresetEffects
---@field kind 'preset'
---@field default string Preset id that enables every preset at once.
---@field presets BlackModern.Preset[]
---@field glow table<string, integer> Glow alpha per syntax role; the glow color is the role color.

local M = {}

local MODULES = {
  ["vscode-black"] = "black-modern.palettes.vscode_black",
  ["christmas-night"] = "black-modern.palettes.christmas_night",
  ["rainy-noir"] = "black-modern.palettes.rainy_noir",
  ["neon-overdrive"] = "black-modern.palettes.neon_overdrive",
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

--- Christmas Night preset ids, the default one first.
---@return string[]
function M.preset_ids()
  local effects = M.get("christmas-night").effects --[[@as BlackModern.PresetEffects]]
  local ids = { effects.default }
  for _, preset in ipairs(effects.presets) do
    ids[#ids + 1] = preset.id
  end
  return ids
end

return M
