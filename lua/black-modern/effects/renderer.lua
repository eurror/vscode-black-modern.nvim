--- Computes row decorations for the current colorscheme and effect options.
local Painter = require('black-modern.effects.painter')
local Scanner = require('black-modern.effects.scanner')
local Stylesheet = require('black-modern.effects.stylesheet')

---@class BlackModern.Renderer
---@field max_columns integer
---@field uses_diagnostics boolean
---@field private scanner BlackModern.Scanner
---@field private painter BlackModern.Painter
local Renderer = {}
Renderer.__index = Renderer

---@param effects BlackModern.EffectsConfig
---@return BlackModern.Renderer
function Renderer.new(effects)
  local normal = vim.api.nvim_get_hl(0, { name = 'Normal', link = false })
  local stylesheet = Stylesheet.new(vim.g.colors_name, normal.bg or 0, effects)
  return setmetatable({
    max_columns = effects.max_columns,
    uses_diagnostics = stylesheet.uses_diagnostics,
    scanner = Scanner.new(),
    painter = Painter.new(stylesheet, normal.fg or 0xFFFFFF, effects.gradient_steps),
  }, Renderer)
end

---@param buf integer
---@param first integer
---@param lines string[]
---@param parser vim.treesitter.LanguageTree
---@param diagnostics BlackModern.DiagnosticIndex
---@return number[][] decorations Per line, flat `start_col, end_col, hl_id, priority`.
function Renderer:render(buf, first, lines, parser, diagnostics)
  local stop = first + #lines
  local spans = self.scanner:collect(parser, buf, first, stop)
  local kinds = self.uses_diagnostics and diagnostics:rows(first, stop) or {}
  local decorations = {}
  for i, line in ipairs(lines) do
    local row = first + i - 1
    decorations[i] = self.painter:paint(line, spans[row], kinds[row])
  end
  return decorations
end

return Renderer
