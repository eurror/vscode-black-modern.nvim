local PREFIX = { fg = 'BlackModernFg', bg = 'BlackModernBg' }

--- Highlight group that sets a single color. Groups are named by color, so equal gradient
--- levels and glow tints share one.
---@param attr 'fg'|'bg'
---@param rgb integer
---@return integer hl_id
return function(attr, rgb)
  local name = ('%s_%06x'):format(PREFIX[attr], rgb)
  vim.api.nvim_set_hl(0, name, { [attr] = rgb })
  return vim.api.nvim_get_hl_id_by_name(name)
end
