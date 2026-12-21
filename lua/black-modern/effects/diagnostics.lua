--- Error and warning ranges of a buffer. Positions live in extmarks, so they follow edits
--- like Neovim's own diagnostic underlines until the source publishes again.
local Strategy = require('black-modern.effects.strategy')

local api = vim.api
local NS = api.nvim_create_namespace('black-modern.diagnostics')
local MAX_COL = 2 ^ 31

local max, min = math.max, math.min

---@class BlackModern.DiagnosticIndex
---@field private buf integer
---@field private kinds? table<integer, integer> Extmark id -> diagnostic kind; nil when stale.
local DiagnosticIndex = {}
DiagnosticIndex.__index = DiagnosticIndex

---@param buf integer
---@return BlackModern.DiagnosticIndex
function DiagnosticIndex.new(buf)
  return setmetatable({ buf = buf }, DiagnosticIndex)
end

--- Diagnostics were published; marks are recreated by the next |sync()|.
function DiagnosticIndex:invalidate()
  self.kinds = nil
end

--- Recreates the marks if stale. Call outside line drawing: on |DiagnosticChanged| or from
--- `on_win` for buffers seen for the first time.
function DiagnosticIndex:sync()
  if self.kinds then
    return
  end
  local buf, severity, kinds = self.buf, vim.diagnostic.severity, {}
  api.nvim_buf_clear_namespace(buf, NS, 0, -1)
  for _, d in ipairs(vim.diagnostic.get(buf, { severity = { min = severity.WARN } })) do
    local ok, id = pcall(api.nvim_buf_set_extmark, buf, NS, d.lnum, d.col, {
      end_row = d.end_lnum or d.lnum,
      end_col = d.end_col or d.col,
      strict = false,
    })
    if ok then
      kinds[id] = d.severity == severity.ERROR and Strategy.ERROR or Strategy.WARNING
    end
  end
  self.kinds = kinds
end

--- Ranges touching rows [srow, erow), as row -> flat `start_col, end_col, kind`.
---@param srow integer
---@param erow integer Exclusive.
---@return table<integer, number[]>
function DiagnosticIndex:rows(srow, erow)
  local index, kinds = {}, self.kinds
  if not kinds or next(kinds) == nil then
    return index
  end
  local marks = api.nvim_buf_get_extmarks(self.buf, NS, { srow, 0 }, { erow - 1, -1 }, {
    details = true,
    overlap = true,
  })
  for _, mark in ipairs(marks) do
    local kind, sr, sc = kinds[mark[1]], mark[2], mark[3]
    local details = mark[4] --[[@as vim.api.keyset.extmark_details]]
    local er, ec = details.end_row or sr, details.end_col or sc
    for row = max(sr, srow), min(er, erow - 1) do
      local s = row == sr and sc or 0
      local e = row == er and ec or MAX_COL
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
