--- Error and warning ranges of a buffer. Positions live in extmarks, so they follow edits
--- like Neovim's own diagnostic underlines until the source publishes again.
local Kind = require('black-modern.effects.kind')
local Ranges = require('black-modern.effects.ranges')

local api = vim.api
local NS = api.nvim_create_namespace('black-modern.diagnostics')

local max, min = math.max, math.min

---@class BlackModern.DiagnosticIndex
---@field private buf integer
---@field private kinds? table<integer, BlackModern.Kind> Extmark id -> diagnostic kind; nil before the first sync.
local DiagnosticIndex = {}
DiagnosticIndex.__index = DiagnosticIndex

---@param mark vim.api.keyset.get_extmark_item
---@return integer srow, integer scol, integer erow, integer ecol
local function mark_range(mark)
  local row, col = mark[2], mark[3]
  local details = mark[4] --[[@as vim.api.keyset.extmark_details]]
  return row, col, details.end_row or row, details.end_col or col
end

---@param buf integer
---@return BlackModern.DiagnosticIndex
function DiagnosticIndex.new(buf)
  return setmetatable({ buf = buf }, DiagnosticIndex)
end

--- Call outside line drawing: from `on_win` for buffers seen for the first time.
function DiagnosticIndex:ensure()
  if not self.kinds then
    self:sync()
  end
end

---@private
---@param start [integer, integer]
---@param stop [integer, integer]
function DiagnosticIndex:marks(start, stop)
  return api.nvim_buf_get_extmarks(self.buf, NS, start, stop, { details = true, overlap = true })
end

--- Recreates the marks from the published diagnostics.
---@return Range4[] touched Ranges marked before or after the update.
function DiagnosticIndex:sync()
  local buf, severity, kinds = self.buf, vim.diagnostic.severity, {}
  local touched = self:ranges()
  api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  for _, d in ipairs(vim.diagnostic.get(buf, { severity = { min = severity.WARN } })) do
    local ok, id = pcall(api.nvim_buf_set_extmark, buf, NS, d.lnum, d.col, {
      end_row = d.end_lnum or d.lnum,
      end_col = d.end_col or d.col,
      strict = false,
    })
    if ok then
      kinds[id] = d.severity == severity.ERROR and Kind.ERROR or Kind.WARNING
    end
  end
  self.kinds = kinds
  return vim.list_extend(touched, self:ranges())
end

---@private
---@return Range4[]
function DiagnosticIndex:ranges()
  if not self.kinds or next(self.kinds) == nil then
    return {}
  end
  return vim.tbl_map(function(mark)
    return { mark_range(mark) }
  end, self:marks({ 0, 0 }, { -1, -1 }))
end

--- Ranges touching rows [srow, erow), as row -> flat `start_col, end_col, kind`.
---@param srow integer
---@param erow integer Exclusive.
---@return table<integer, integer[]>
function DiagnosticIndex:rows(srow, erow)
  local index, kinds = {}, self.kinds
  if not kinds or next(kinds) == nil then
    return index
  end
  for _, mark in ipairs(self:marks({ srow, 0 }, { erow - 1, -1 })) do
    local kind = kinds[mark[1]]
    local sr, sc, er, ec = mark_range(mark)
    for row = max(sr, srow), min(er, erow - 1) do
      local s, e = Ranges.columns(row, sr, sc, er, ec)
      if kind and e > s then
        local list = index[row] or {}
        index[row] = list
        local n = #list
        list[n + 1], list[n + 2], list[n + 3] = s, e, kind
      end
    end
  end
  return index
end

function DiagnosticIndex:dispose()
  if self.kinds and api.nvim_buf_is_valid(self.buf) then
    api.nvim_buf_clear_namespace(self.buf, NS, 0, -1)
  end
  self.kinds = nil
end

return DiagnosticIndex
