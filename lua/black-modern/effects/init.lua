--- Glow and gradient renderer. A single decoration provider draws ephemeral extmarks for
--- the rows Neovim is redrawing, so cost scales with the screen, not with the file.
local BufferState = require('black-modern.effects.buffer')
local Prefetcher = require('black-modern.effects.prefetcher')
local Renderer = require('black-modern.effects.renderer')
-- Loading the highlighter registers its provider first, so syntax trees are parsed
-- for a window before this provider reads them.
local TSHighlighter = require('vim.treesitter.highlighter')

local api = vim.api

---@class BlackModern.Engine
---@field private effects BlackModern.EffectsConfig
---@field private ns integer
---@field private states table<integer, BlackModern.BufferState>
---@field private prefetcher BlackModern.Prefetcher
---@field private mark vim.api.keyset.set_extmark Reused extmark options.
---@field private stale boolean Whether the renderer must be created again.
---@field private renderer? BlackModern.Renderer nil while effects are off.
local Engine = {}
Engine.__index = Engine

---@param effects BlackModern.EffectsConfig
---@return BlackModern.Engine
function Engine.new(effects)
  local self = setmetatable({
    effects = effects,
    ns = api.nvim_create_namespace('black-modern.effects'),
    states = {},
    prefetcher = Prefetcher.new(),
    stale = true,
    mark = { ephemeral = true, strict = false, end_row = 0, end_col = 0, hl_group = 0, priority = 0 },
  }, Engine)
  self:register_autocmds()
  self:register_provider()
  return self
end

---@private
function Engine:register_autocmds()
  local group = api.nvim_create_augroup('BlackModernEffects', { clear = true })
  api.nvim_create_autocmd('ColorScheme', {
    group = group,
    callback = function()
      self.stale = true
    end,
  })
  api.nvim_create_autocmd('DiagnosticChanged', {
    group = group,
    callback = function(args)
      local state = self.states[args.buf]
      if state then
        state:diagnostics_changed()
      end
    end,
  })
  api.nvim_create_autocmd('BufUnload', {
    group = group,
    callback = function(args)
      self:drop(args.buf)
    end,
  })
end

---@private
function Engine:register_provider()
  local provider = {
    on_win = function(_, win, buf, toprow, botrow)
      return self:on_win(win, buf, toprow, botrow)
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

---@param effects BlackModern.EffectsConfig
function Engine:configure(effects)
  self.effects = effects
  self.stale = true
end

---@private
function Engine:refresh()
  self.stale = false
  if self.effects.glow or self.effects.gradient then
    self.renderer = Renderer.new(self.effects)
    return
  end
  self.renderer = nil
  for buf in pairs(self.states) do
    self:drop(buf)
  end
end

---@private
---@param buf integer
---@param parser vim.treesitter.LanguageTree
---@return BlackModern.BufferState
function Engine:state(buf, parser)
  local state = self.states[buf]
  if not state or state.parser ~= parser then
    self:drop(buf)
    state = BufferState.new(buf, parser)
    self.states[buf] = state
  end
  return state
end

---@private
---@param win integer
---@param buf integer
---@param toprow integer
---@param botrow integer
---@return boolean
function Engine:on_win(win, buf, toprow, botrow)
  if self.stale then
    self:refresh()
  end
  local highlighter = self.renderer and TSHighlighter.active[buf]
  if not highlighter then
    return false
  end
  local state = self:state(buf, highlighter.tree)
  state:begin(self.renderer, botrow)
  self.prefetcher:request(win, state, toprow, botrow)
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
    local decorations = state:decorations(row)
    mark.end_row = row
    for i = 1, #decorations, 4 do
      mark.end_col, mark.hl_group, mark.priority = decorations[i + 1], decorations[i + 2], decorations[i + 3]
      api.nvim_buf_set_extmark(buf, ns, row, decorations[i], mark)
    end
  end
end

return Engine
