local M = {}

---@class BlackModern.VisibleTree
---@field root TSNode
---@field lang string
---@field ranges Range4[] Included ranges touching the requested rows.

---@param tree TSTree
---@param region? Range6[]
---@return integer first
---@return integer last
local function bounds(tree, region)
  if region and #region > 0 then
    return region[1][1], region[#region][4]
  end
  local first, _, last = tree:root():range()
  return first, last
end

--- Included ranges of a tree that touch rows [srow, erow). Injected trees cover only parts
--- of the buffer (e.g. not the `>` of a markdown block quote around inline code).
---@param tree TSTree
---@param srow integer
---@param erow integer Exclusive.
---@return Range4[]
local function visible_ranges(tree, srow, erow)
  local result = {}
  for _, range in ipairs(tree:included_ranges(false)) do
    if range[1] < erow and range[3] >= srow then
      result[#result + 1] = range
    end
  end
  return result
end

---@param ltree vim.treesitter.LanguageTree
---@param srow integer
---@param erow integer Exclusive.
---@param result BlackModern.VisibleTree[]
local function append(ltree, srow, erow, result)
  local regions = ltree:included_regions()
  for i, tree in pairs(ltree:trees()) do
    if tree then
      local first, last = bounds(tree, regions[i])
      if first < erow and last >= srow then
        result[#result + 1] = { root = tree:root(), lang = ltree:lang(), ranges = visible_ranges(tree, srow, erow) }
      end
    end
  end
  for _, child in pairs(ltree:children()) do
    append(child, srow, erow, result)
  end
end

---@param parser vim.treesitter.LanguageTree
---@param srow integer
---@param erow integer Exclusive.
---@return BlackModern.VisibleTree[] trees Parents before children.
function M.visible(parser, srow, erow)
  local result = {}
  append(parser, srow, erow, result)
  return result
end

return M
