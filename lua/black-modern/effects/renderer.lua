local Painter = require('black-modern.effects.painter')
local Scanner = require('black-modern.effects.scanner')

---@class BlackModern.Renderer
---@field max_columns integer
---@field uses_diagnostics boolean
---@field private scanner BlackModern.Scanner
---@field private painter BlackModern.Painter
local Renderer = {}
Renderer.__index = Renderer

---@param profile BlackModern.Profile
---@return BlackModern.Renderer
function Renderer.new(profile)
  return setmetatable({
    max_columns = profile.max_columns,
    uses_diagnostics = profile.strategy.diagnostics,
    scanner = Scanner.new(),
    painter = Painter.new(profile),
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
