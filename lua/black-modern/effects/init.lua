--- Glow and gradient renderer. A single decoration provider draws ephemeral extmarks for
--- the rows Neovim is redrawing, so cost scales with the screen, not with the file.
local BufferState = require('black-modern.effects.buffer')
local Painter = require('black-modern.effects.painter')
local Profile = require('black-modern.effects.profile')
local Scanner = require('black-modern.effects.scanner')
local Swatches = require('black-modern.effects.swatches')
-- Loading the highlighter registers its provider first, so syntax trees are parsed
-- for a window before this provider reads them.
local TSHighlighter = require('vim.treesitter.highlighter')

local api = vim.api

---@class BlackModern.Engine : BlackModern.Pipeline
---@field private config BlackModern.Config
---@field private ns integer
---@field private states table<integer, BlackModern.BufferState>
---@field private generation integer
---@field private swatches BlackModern.Swatches
---@field private mark vim.api.keyset.set_extmark Reused extmark options.
---@field profile? BlackModern.Profile
local Engine = {}
Engine.__index = Engine

---@param config BlackModern.Config
---@return BlackModern.Engine
function Engine.new(config)
  local self = setmetatable({
    config = config,
    ns = api.nvim_create_namespace('black-modern.effects'),
    states = {},
    generation = 0,
    swatches = Swatches.new(),
    scanner = Scanner.new(),
    mark = { ephemeral = true, strict = false, end_row = 0, end_col = 0, hl_group = 0, priority = 0 },
  }, Engine)
  self:refresh()
  self:attach()
  return self
end

---@private
function Engine:attach()
  local group = api.nvim_create_augroup('BlackModernEffects', { clear = true })
  api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = function()
      self:refresh()
    end,
  })
  api.nvim_create_autocmd('DiagnosticChanged', {
    group = group,
    callback = function(args)
      local state = self.states[args.buf]
      if state then
        state:diagnostics_changed(self.diagnostics)
      end
    end,
  })
  api.nvim_create_autocmd('BufUnload', {
    group = group,
    callback = function(args)
      self:drop(args.buf)
    end,
  })

  local provider = {
    on_win = function(_, _, buf, toprow, botrow)
      return self:on_win(buf, toprow, botrow)
    end,
  }
  if vim.fn.has('nvim-0.12') == 1 then
    provider.on_range = function(_, _, buf, srow, _, erow, ecol)
      self:draw(buf, srow, ecol > 0 and erow or erow - 1)
    end
  else
    provider.on_line = function(_, _, buf, row)
      self:draw(buf, row, row)
    end
  end
  api.nvim_set_decoration_provider(self.ns, provider)
end

---@private
---@param buf integer
function Engine:drop(buf)
  local state = self.states[buf]
  if state then
    state:dispose()
    self.states[buf] = nil
  end
end

--- Re-resolves the profile for the current colorscheme and configuration.
function Engine:refresh()
  self.generation = self.generation + 1
  self.swatches:reset()
  self.scanner:reset()
  self.profile = Profile.resolve(vim.g.colors_name, self.config.effects, self.swatches)
  self.painter = self.profile and Painter.new(self.profile) or nil
  self.diagnostics = self.profile ~= nil and self.profile.strategy.diagnostics
  if not self.profile then
    for buf in pairs(self.states) do
      self:drop(buf)
    end
  end
end

---@param config BlackModern.Config
function Engine:configure(config)
  self.config = config
  self:refresh()
  api.nvim__redraw({ valid = false, flush = true })
end

---@private
---@return boolean
function Engine:on_win(buf, _, botrow)
  if not self.profile then
    return false
  end
  local highlighter = TSHighlighter.active[buf]
  if not highlighter then
    return false
  end
  local state = self.states[buf]
  if not state or state.parser ~= highlighter.tree then
    if state then
      state:dispose()
    end
    state = BufferState.new(buf, highlighter.tree)
    self.states[buf] = state
  end
  state:begin(self.generation, botrow, self.diagnostics)
  return true
end

---@private
---@param buf integer
---@param first integer
---@param last integer Inclusive.
function Engine:draw(buf, first, last)
  local state = self.states[buf]
  if not state then
    return
  end
  local mark, ns = self.mark, self.ns
  for row = first, last do
    local decorations = state:decorations(row, self)
    mark.end_row = row
    for i = 1, #decorations, 4 do
      mark.end_col, mark.hl_group, mark.priority = decorations[i + 1], decorations[i + 2], decorations[i + 3]
      api.nvim_buf_set_extmark(buf, ns, row, decorations[i], mark)
    end
  end
end

return Engine
