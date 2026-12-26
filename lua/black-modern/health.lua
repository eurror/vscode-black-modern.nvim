--- `:checkhealth black-modern`
local M = {}

function M.check()
  local health = vim.health
  health.start('black-modern')

  if vim.fn.has('nvim-0.10') == 1 then
    health.ok('Neovim ' .. tostring(vim.version()))
  else
    health.error('Neovim 0.10 or newer is required')
  end

  if vim.o.termguicolors then
    health.ok("'termguicolors' is enabled")
  else
    health.warn("'termguicolors' is disabled; theme colors and gradients need 24-bit color")
  end

  local names = require('black-modern.palettes').names()
  local current = vim.g.colors_name
  if vim.tbl_contains(names, current) then
    health.ok(('Colorscheme %q is active'):format(current))
  else
    health.info(('Bundled colorschemes: %s'):format(table.concat(names, ', ')))
  end

  if not require('black-modern').config().effects.gradient then
    health.info('Gradient is off; turn it on with `:BlackModern enable`')
    return
  end
  health.ok('Gradient is on')

  local buf = vim.api.nvim_get_current_buf()
  if require('vim.treesitter.highlighter').active[buf] then
    health.ok('Tree-sitter highlighting is active in the current buffer')
  else
    health.warn('Tree-sitter highlighting is not active in the current buffer; effects need it', {
      'Start it with `vim.treesitter.start()`, e.g. from a FileType autocommand',
    })
  end
end

return M
