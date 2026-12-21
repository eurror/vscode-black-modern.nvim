--- A colorscheme built from a palette.
local Groups = require('black-modern.theme.groups')

---@class BlackModern.Theme
---@field palette BlackModern.Palette Resolved palette.
---@field private on_highlights? fun(groups: table<string, vim.api.keyset.highlight>, palette: BlackModern.Palette)
local Theme = {}
Theme.__index = Theme

---@param palette BlackModern.Palette
---@param config BlackModern.Config
---@return BlackModern.Theme
function Theme.new(palette, config)
  return setmetatable({ palette = Groups.resolve(palette), on_highlights = config.on_highlights }, Theme)
end

---@return table<string, vim.api.keyset.highlight>
function Theme:highlights()
  local groups = Groups.build(self.palette)
  if self.on_highlights then
    self.on_highlights(groups, self.palette)
  end
  return groups
end

--- Replaces the current colorscheme; Neovim emits |ColorScheme| afterwards.
function Theme:apply()
  if vim.g.colors_name then
    vim.cmd('highlight clear')
  end
  vim.o.background = 'dark'
  vim.g.colors_name = self.palette.name
  for name, spec in pairs(self:highlights()) do
    vim.api.nvim_set_hl(0, name, spec)
  end
  for index, color in ipairs(Groups.terminal(self.palette)) do
    vim.g['terminal_color_' .. (index - 1)] = color
  end
end

return Theme
