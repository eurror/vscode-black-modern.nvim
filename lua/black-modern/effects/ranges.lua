local M = {}

local MAX_COL = 2 ^ 31

---@param row integer
---@param srow integer
---@param scol integer
---@param erow integer
---@param ecol integer
---@return integer start_col
---@return integer end_col
function M.columns(row, srow, scol, erow, ecol)
  return row == srow and scol or 0, row == erow and ecol or MAX_COL
end

--- `(r1, c1)` is before `(r2, c2)`.
---@return boolean
function M.before(r1, c1, r2, c2)
  return r1 < r2 or (r1 == r2 and c1 < c2)
end

return M
