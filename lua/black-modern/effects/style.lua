--- Precomputed rendering data for one effect: quantized gradient colors.
local Color = require('black-modern.color')
local swatch = require('black-modern.effects.swatch')

---@alias BlackModern.Style integer[] Highlight id per gradient level (1-based).

local M = {}

---@param stops integer[]
---@param steps integer
---@return BlackModern.Style
function M.new(stops, steps)
  local ids = {}
  for level = 1, steps do
    ids[level] = swatch(Color.sample(stops, (level - 1) / (steps - 1)))
  end
  return ids
end

return M
