--- Shared setup for end-to-end specs: a child Neovim with a UI showing a tree-sitter buffer.
local Screen = require('screen')

local M = {}

---@param lines string[]
---@param colorscheme string
---@param opts? table `require('black-modern').setup()` options.
---@param lang? string Tree-sitter language, `lua` by default.
---@return Screen
function M.open(lines, colorscheme, opts, lang)
  local screen = Screen.new(80, 16)
  screen:lua(
    [[
    local lines, colorscheme, opts, lang = ...
    vim.o.termguicolors = true
    vim.o.signcolumn = 'no'
    vim.diagnostic.config({ signs = false, virtual_text = false })
    if opts ~= vim.NIL then
      require('black-modern').setup(opts)
    end
    local buf = vim.api.nvim_get_current_buf()
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.treesitter.start(buf, lang)
    vim.treesitter.get_parser(buf):parse(true)
    vim.cmd.colorscheme(colorscheme)
    vim.cmd('redraw!')
  ]],
    lines,
    colorscheme,
    opts or vim.NIL,
    lang or 'lua'
  )
  return screen
end

---@param screen Screen
---@param command string Ex command run before a full redraw.
function M.run(screen, command)
  screen:lua("vim.cmd(...); vim.cmd('redraw!')", command)
end

---@return integer?
function M.fg(screen, row, col)
  return screen:cell(row, col).attrs.foreground
end

--- Cell background; `default` stands for the editor background, which UIs omit.
---@return integer
function M.bg(screen, row, col, default)
  return screen:cell(row, col).attrs.background or default
end

--- Foregrounds of a run of cells.
---@return integer[]
function M.fgs(screen, row, first, last)
  local colors = {}
  for col = first, last do
    colors[#colors + 1] = M.fg(screen, row, col)
  end
  return colors
end

---@param rgb integer?
---@return integer r, integer g, integer b
function M.channels(rgb)
  assert(rgb, 'cell has no color')
  return math.floor(rgb / 0x10000) % 0x100, math.floor(rgb / 0x100) % 0x100, rgb % 0x100
end

function M.hex(rgb)
  return rgb and ('#%06x'):format(rgb) or 'nil'
end

--- Asserts with a readable message.
function M.eq(expected, actual, what)
  if expected ~= actual then
    error(('%s: expected %s, got %s'):format(what or 'value', tostring(expected), tostring(actual)), 2)
  end
end

return M
