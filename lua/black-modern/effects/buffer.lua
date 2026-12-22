--- Per-buffer cache of row decorations. Rows are computed lazily in chunks (one
--- tree-sitter query cursor per chunk). Edits shift cached rows and drop only the edited
--- ones; reparses drop only the rows whose syntax changed.
local DiagnosticIndex = require('black-modern.effects.diagnostics')

--- Rows scanned with one query cursor; bounded so folds and far scroll targets stay cheap.
local CHUNK_ROWS = 128
--- Cache size that triggers a reset, bounding memory while scrolling through huge files.
local MAX_CACHED_ROWS = 2048

---@class BlackModern.BufferState
---@field parser vim.treesitter.LanguageTree
---@field private buf integer
---@field private rows table<integer, number[]>
---@field private cached integer
---@field private botrow integer
---@field private renderer? BlackModern.Renderer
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
    botrow = 0,
    diagnostics = DiagnosticIndex.new(buf),
  }, BufferState)
  self:subscribe()
  return self
end

---@private
function BufferState:subscribe()
  local function reset()
    self:invalidate()
  end
  -- Neovim < 0.11 returns no unregister function; stale callbacks then only touch a
  -- cache nobody reads.
  self.unregister = self.parser:register_cbs({
    on_bytes = function(_, _, start_row, _, _, old_rows, _, _, new_rows)
      self:edited(start_row, old_rows, new_rows)
    end,
    on_changedtree = function(changes)
      for _, change in ipairs(changes) do
        self:drop(change[1], change[4])
      end
    end,
    on_child_added = reset,
    on_child_removed = reset,
  }, true)
end

---@private
function BufferState:invalidate()
  self.rows = {}
  self.cached = 0
end

---@private
---@param first integer
---@param last integer Inclusive.
function BufferState:drop(first, last)
  if self.cached == 0 then
    return
  end
  if last - first > MAX_CACHED_ROWS then
    return self:invalidate()
  end
  local rows = self.rows
  for row = first, last do
    if rows[row] then
      rows[row] = nil
      self.cached = self.cached - 1
    end
  end
end

--- Text in rows [start_row, start_row + old_rows] became [start_row, start_row + new_rows].
---@private
---@param start_row integer
---@param old_rows integer
---@param new_rows integer
function BufferState:edited(start_row, old_rows, new_rows)
  local delta, last = new_rows - old_rows, start_row + old_rows
  if delta == 0 then
    return self:drop(start_row, last)
  end
  local shifted, cached = {}, 0
  for row, decorations in pairs(self.rows) do
    if row < start_row or row > last then
      shifted[row > last and row + delta or row] = decorations
      cached = cached + 1
    end
  end
  self.rows, self.cached = shifted, cached
end

--- Marks are recreated right away, like Neovim's underlines, so edits made before the
--- next redraw move them too. They stay current while the theme ignores diagnostics,
--- ready for switching back to one that styles them.
function BufferState:diagnostics_changed()
  for _, range in ipairs(self.diagnostics:sync()) do
    self:drop(range[1], range[3])
  end
end

function BufferState:dispose()
  if self.unregister then
    self.unregister()
    self.unregister = nil
  end
  self.diagnostics:dispose()
  self.renderer = nil
end

--- Starts a window redraw.
---@param renderer BlackModern.Renderer
---@param botrow integer Last buffer row of the window being drawn.
function BufferState:begin(renderer, botrow)
  if renderer ~= self.renderer then
    self.renderer = renderer
    self:invalidate()
  end
  self.botrow = botrow
  if renderer.uses_diagnostics then
    self.diagnostics:ensure()
  end
end

---@private
function BufferState:store(row, decorations)
  self.rows[row] = decorations
  self.cached = self.cached + 1
end

--- Lines from `row` up to `limit`, the next cached row or a long line.
---@private
---@param row integer
---@param limit integer Exclusive.
---@return string[]
function BufferState:pending_lines(row, limit)
  local stop = math.min(row + CHUNK_ROWS, limit)
  for r = row + 1, stop - 1 do
    if self.rows[r] then
      stop = r
      break
    end
  end
  local lines = vim.api.nvim_buf_get_lines(self.buf, row, stop, false)
  for i, line in ipairs(lines) do
    if #line > self.renderer.max_columns then
      return vim.list_slice(lines, 1, i - 1)
    end
  end
  return lines
end

---@private
---@param row integer
---@param limit integer Exclusive.
function BufferState:fill(row, limit)
  if self.cached >= MAX_CACHED_ROWS then
    self:invalidate()
  end
  local lines = self:pending_lines(row, limit)
  if #lines == 0 then
    return self:store(row, {})
  end
  local rendered = self.renderer:render(self.buf, row, lines, self.parser, self.diagnostics)
  for i, decorations in ipairs(rendered) do
    self:store(row + i - 1, decorations)
  end
end

---@param row integer
---@return number[] decorations Flat `start_col, end_col, hl_id, priority`.
function BufferState:decorations(row)
  if not self.rows[row] then
    self:fill(row, math.max(self.botrow, row) + 1)
  end
  return self.rows[row]
end

---@private
---@param first integer
---@param limit integer Exclusive.
function BufferState:fill_missing(first, limit)
  for row = first, limit - 1 do
    if not self.rows[row] then
      self:fill(row, limit)
    end
  end
end

---@param toprow integer
---@param botrow integer
function BufferState:prefetch(toprow, botrow)
  if not self.renderer or not vim.api.nvim_buf_is_loaded(self.buf) or not self.parser:is_valid(true) then
    return
  end
  local page = math.min(botrow - toprow + 1, CHUNK_ROWS)
  self:fill_missing(botrow + 1, math.min(botrow + 1 + page, vim.api.nvim_buf_line_count(self.buf)))
  self:fill_missing(math.max(toprow - page, 0), toprow)
end

return BufferState
