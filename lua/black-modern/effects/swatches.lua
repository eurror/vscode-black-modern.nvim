--- Single-attribute highlight groups deduplicated by color, so every gradient level
--- and glow tint shared by several styles costs one group.
---@class BlackModern.Swatches
---@field private ids table<string, table<integer, integer>>
local Swatches = {}
Swatches.__index = Swatches

local PREFIX = { fg = 'BlackModernFg', bg = 'BlackModernBg' }

---@return BlackModern.Swatches
function Swatches.new()
  return setmetatable({ ids = { fg = {}, bg = {} } }, Swatches)
end

--- Groups are wiped by `:highlight clear`, so call this on |ColorScheme|.
function Swatches:reset()
  self.ids = { fg = {}, bg = {} }
end

---@param attr 'fg'|'bg'
---@param rgb integer
---@return integer hl_id
function Swatches:get(attr, rgb)
  local ids = self.ids[attr]
  local id = ids[rgb]
  if not id then
    local name = ('%s_%06x'):format(PREFIX[attr], rgb)
    vim.api.nvim_set_hl(0, name, { [attr] = rgb })
    id = vim.api.nvim_get_hl_id_by_name(name)
    ids[rgb] = id
  end
  return id
end

return Swatches
