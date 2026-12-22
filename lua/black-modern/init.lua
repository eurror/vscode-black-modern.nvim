--- Public API of the VSCode Black Modern themes and editor effects.
local Config = require('black-modern.config')
local Palettes = require('black-modern.palettes')

local M = {}

---@type BlackModern.Config
local config = Config.new()
---@type BlackModern.Engine?
local engine

--- The engine is created on first need, so disabled effects cost nothing.
local function sync_engine()
  if engine then
    engine:configure(config.effects)
  elseif config.effects.enabled then
    engine = require('black-modern.effects').new(config.effects)
  end
end

local function redraw()
  if engine and vim.v.vim_did_enter == 1 then
    vim.api.nvim__redraw({ valid = false, flush = true })
  end
end

--- Configures themes and effects. Optional: themes load with defaults without it.
---@param opts? table See |black-modern-config|.
function M.setup(opts)
  config = Config.new(opts)
  sync_engine()
  redraw()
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

--- Updates effect options at runtime, e.g. `set_effects({ glow = false })`.
---@param patch table<string, any> Fields of |black-modern-config| `effects`.
function M.set_effects(patch)
  config = Config.normalize(vim.tbl_extend('force', config, {
    effects = vim.tbl_extend('force', config.effects, patch),
  }))
  sync_engine()
  redraw()
end

---@return BlackModern.Profile? profile Active effect profile, nil when effects are off.
function M.profile()
  return engine and engine:profile()
end

return M
