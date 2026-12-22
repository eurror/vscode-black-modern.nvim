--- Public API of the VSCode Black Modern themes and editor effects.
local Config = require('black-modern.config')
local Palettes = require('black-modern.palettes')

local M = {}

---@type BlackModern.Config
local config = Config.new()
---@type BlackModern.Engine?
local engine

--- The engine is loaded on first need, so disabled effects cost nothing.
local function sync_engine()
  local effects = config.effects
  if engine then
    engine:configure(effects)
  elseif effects.glow or effects.gradient then
    engine = require('black-modern.effects').new(effects)
  end
end

---@param new_config BlackModern.Config
local function apply(new_config)
  config = new_config
  sync_engine()
  if engine and vim.v.vim_did_enter == 1 then
    vim.api.nvim__redraw({ valid = false, flush = true })
  end
end

--- Configures themes and effects. Optional: themes load with defaults without it.
---@param opts? table See |black-modern-config|.
function M.setup(opts)
  apply(Config.new(opts))
end

---@return BlackModern.Config
function M.config()
  return vim.deepcopy(config)
end

--- Applies a bundled colorscheme; used by the `colors/*.lua` files.
---@param name string
function M.load(name)
  local palette = Palettes.get(name)
  if not palette then
    error(('black-modern: unknown colorscheme %q'):format(name))
  end
  require('black-modern.theme').new(palette, config):apply()
  sync_engine()
end

--- Updates effect options at runtime, e.g. `set_effects({ glow = true })`.
---@param patch table<string, any> Fields of |black-modern-config| `effects`.
function M.set_effects(patch)
  apply(Config.new({
    effects = vim.tbl_extend('force', config.effects, patch),
    on_highlights = config.on_highlights,
  }))
end

return M
