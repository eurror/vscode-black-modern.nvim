--- Rendering benchmark: `nvim --headless --clean -l tests/bench.lua [lines] [colorscheme] [lua|markdown]`.
--- Measures redraw time in a child Neovim with an attached UI, effects on vs off.
dofile(vim.fs.dirname(debug.getinfo(1, 'S').source:sub(2)) .. '/bootstrap.lua')

local Screen = require('screen')

local BLOCKS = {}

BLOCKS.lua = {
  '-- Section %d: helpers for the generated benchmark file',
  'local M%d = { name = "module %d", size = %d, enabled = true }',
  'function M%d.compute(items, factor)',
  '  local total = 0',
  '  for index, item in ipairs(items) do',
  '    if item.value ~= nil and index %% 2 == 0 then',
  '      total = total + item.value * factor / 3.14',
  '    else',
  '      total = total - string.format("%%d", index):len()',
  '    end',
  '  end',
  '  return total, "done: " .. tostring(total)',
  'end',
  '',
}

BLOCKS.markdown = {
  '# Section %d',
  '',
  'Some *emphasis* with `code` and a [link](https://example.com/%d).',
  '',
  '```lua',
  'local value = %d',
  '```',
  '',
}

--- Generates `count` lines of varied code.
local function source(count, lang)
  local lines, block = {}, 0
  while #lines < count do
    block = block + 1
    for _, template in ipairs(BLOCKS[lang]) do
      lines[#lines + 1] = template:gsub('%%d', tostring(block)):gsub('%%%%', '%%')
    end
  end
  return vim.list_slice(lines, 1, count)
end

local MEASURE = [[
  local frames, keys = ...
  local feed = vim.api.nvim_replace_termcodes(keys, true, false, true)
  local start = vim.uv.hrtime()
  for _ = 1, frames do
    vim.cmd('normal! ' .. feed)
    vim.cmd('redraw')
  end
  return (vim.uv.hrtime() - start) / 1e6 / frames
]]

local function measure(screen, label)
  local result = {}
  result.full = screen:lua([[
    local start = vim.uv.hrtime()
    vim.cmd('redraw!')
    return (vim.uv.hrtime() - start) / 1e6
  ]])
  screen:lua("vim.cmd('normal! gg')")
  result.line = screen:lua(MEASURE, 300, '<C-e>')
  result.page = screen:lua(MEASURE, 200, '<C-f>')
  result.edit = screen:lua([[
    vim.cmd('normal! 50%')
    local start = vim.uv.hrtime()
    for i = 1, 100 do
      vim.api.nvim_buf_set_text(0, vim.fn.line('.') - 1, 0, vim.fn.line('.') - 1, 0, { 'x' })
      vim.cmd('redraw')
    end
    return (vim.uv.hrtime() - start) / 1e6 / 100
  ]])
  io.stdout:write(
    ('%-12s full redraw %6.2f ms | scroll line %5.2f ms | scroll page %5.2f ms | edit %5.2f ms\n'):format(
      label,
      result.full,
      result.line,
      result.page,
      result.edit
    )
  )
  return result
end

local count = tonumber(arg[1]) or 100000
local colorscheme = arg[2] or 'neon-overdrive'
local lang = arg[3] or 'lua'
local results = {}
for _, enabled in ipairs({ false, true }) do
  local screen = Screen.new(160, 50)
  screen:lua(
    [[
  local lines, colorscheme, enabled, lang = ...
  vim.o.termguicolors = true
  require('black-modern').setup({ effects = { glow = enabled, gradient = enabled } })
  vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
  vim.treesitter.start(0, lang)
  vim.treesitter.get_parser(0):parse(true)
  vim.cmd.colorscheme(colorscheme)
]],
    source(count, lang),
    colorscheme,
    enabled,
    lang
  )
  results[enabled and 'on' or 'off'] = measure(screen, enabled and 'effects on' or 'effects off')
  screen:close()
end
io.stdout:write(
  ('overhead     full redraw %+6.2f ms | scroll line %+5.2f ms | scroll page %+5.2f ms | edit %+5.2f ms\n'):format(
    results.on.full - results.off.full,
    results.on.line - results.off.line,
    results.on.page - results.off.page,
    results.on.edit - results.off.edit
  )
)
