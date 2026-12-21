--- Per-buffer cache of row decorations. Rows are computed lazily in chunks (one
--- tree-sitter query cursor per chunk). Edits shift cached rows and drop only the edited
--- ones; reparses drop only the rows whose syntax changed.
local DiagnosticIndex = require('black-modern.effects.diagnostics')
local Painter = require('black-modern.effects.painter')

--- Rows scanned with one query cursor; bounded so folds and far scroll targets stay cheap.
local CHUNK_ROWS = 128
--- Cache size that triggers a reset, bounding memory while scrolling through huge files.
local MAX_CACHED_ROWS = 2048

---@class BlackModern.Pipeline
---@field scanner BlackModern.Scanner
---@field painter BlackModern.Painter
---@field diagnostics boolean

---@class BlackModern.BufferState
---@field buf integer
---@field parser vim.treesitter.LanguageTree
---@field private rows table<integer, number[]>
---@field private cached integer
---@field private generation integer
---@field private botrow integer
---@field private diagnostics BlackModern.DiagnosticIndex
---@field private unregister? fun()
local BufferState = {}
BufferState.__index = BufferState

---@param buf integer
---@param parser vim.treesitter.LanguageTree
---@return BlackModern.BufferState
function BufferState.new(buf, parser)
  local self = setmetatable({
    buf = buf,
    parser = parser,
    rows = {},
    cached = 0,
    generation = -1,
    botrow = 0,
    diagnostics = DiagnosticIndex.new(buf),
  }, BufferState)
  local function invalidate()
    self:invalidate()
  end
  -- Neovim < 0.11 returns no unregister function; stale callbacks then only touch a
  -- cache nobody reads.
  self.unregister = parser:register_cbs({
    on_bytes = function(_, _, start_row, _, _, old_rows, _, _, new_rows)
      self:edited(start_row, old_rows, new_rows)
    end,
    on_changedtree = function(changes)
      self:changed(changes)
    end,
    on_child_added = invalidate,
    on_child_removed = invalidate,
  }, true)
  return self
end

function BufferState:invalidate()
  self.rows = {}
  self.cached = 0
end

--- Text in rows [start_row, start_row + old_rows] became [start_row, start_row + new_rows].
---@param start_row integer
---@param old_rows integer
---@param new_rows integer
function BufferState:edited(start_row, old_rows, new_rows)
  local rows, delta, last = self.rows, new_rows - old_rows, start_row + old_rows
  if delta == 0 then
    for row = start_row, last do
      if rows[row] then
        rows[row] = nil
        self.cached = self.cached - 1
      end
    end
    return
  end
  local shifted, cached = {}, 0
  for row, decorations in pairs(rows) do
    if row < start_row or row > last then
      shifted[row > last and row + delta or row] = decorations
      cached = cached + 1
    end
  end
  self.rows, self.cached = shifted, cached
end

--- Drops rows whose syntax tree changed after a parse.
---@param changes Range6[]
function BufferState:changed(changes)
  for _, change in ipairs(changes) do
    local first, last = change[1], change[4]
    if last - first > MAX_CACHED_ROWS then
      return self:invalidate()
    end
    for row = first, last do
      if self.rows[row] then
        self.rows[row] = nil
        self.cached = self.cached - 1
      end
    end
  end
end

--- Marks are recreated right away, like Neovim's underlines, so edits made before the
--- next redraw move them too. They stay current while the profile ignores diagnostics,
--- ready for switching back to one that styles them.
---@param styled boolean Whether the current profile styles diagnostics.
function BufferState:diagnostics_changed(styled)
  self.diagnostics:invalidate()
  self.diagnostics:sync()
  if styled then
    self:invalidate()
  end
end

function BufferState:dispose()
  if self.unregister then
    self.unregister()
    self.unregister = nil
  end
  self.diagnostics:dispose()
end

--- Starts a window redraw.
---@param generation integer Effect profile generation.
---@param botrow integer Last buffer row of the window being drawn.
---@param diagnostics boolean Whether the profile styles diagnostics.
function BufferState:begin(generation, botrow, diagnostics)
  if generation ~= self.generation then
    self.generation = generation
    self:invalidate()
  end
  self.botrow = botrow
  if diagnostics then
    self.diagnostics:sync()
  end
end

---@private
function BufferState:store(row, decorations)
  self.rows[row] = decorations
  self.cached = self.cached + 1
end

--- Computes rows from `row` up to the window bottom, the next cached row or a long line.
---@private
---@param row integer
---@param pipeline BlackModern.Pipeline
function BufferState:fill(row, pipeline)
  if self.cached >= MAX_CACHED_ROWS then
    self:invalidate()
  end
  local stop = math.min(row + CHUNK_ROWS, math.max(self.botrow + 1, row + 1))
  for r = row + 1, stop - 1 do
    if self.rows[r] then
      stop = r
      break
    end
  end
  local lines = vim.api.nvim_buf_get_lines(self.buf, row, stop, false)
  local count, max_columns = #lines, pipeline.painter.max_columns
  for i = 1, count do
    if #lines[i] > max_columns then
      count = i - 1
      break
    end
  end
  if count == 0 then
    return self:store(row, Painter.EMPTY)
  end
  stop = row + count

  local spans = {}
  for r = row, stop - 1 do
    spans[r] = {}
  end
  pipeline.scanner:collect(self.parser, self.buf, row, stop, spans)
  local diags = pipeline.diagnostics and self.diagnostics:rows(row, stop) or nil
  for r = row, stop - 1 do
    self:store(r, pipeline.painter:paint(lines[r - row + 1], spans[r], diags and diags[r]))
  end
end

---@param row integer
---@param pipeline BlackModern.Pipeline
---@return number[] decorations Flat `start_col, end_col, hl_id, priority`.
function BufferState:decorations(row, pipeline)
  if not self.rows[row] then
    self:fill(row, pipeline)
  end
  return self.rows[row]
end

return BufferState
