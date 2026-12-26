--- Highlight group that sets the text color. Groups are named by color, so equal gradient
--- levels share one.
---@param rgb integer
---@return integer hl_id
return function(rgb)
  local name = ('BlackModernFg_%06x'):format(rgb)
  vim.api.nvim_set_hl(0, name, { fg = rgb })
  return vim.api.nvim_get_hl_id_by_name(name)
end
