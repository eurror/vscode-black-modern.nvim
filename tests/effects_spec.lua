local F = require('fixture')

local CODE = {
  'local function greet(name)',
  '  return "hello " .. name',
  'end',
}
local HEADLIGHTS = 0xE6E8EA

local EFFECTS_ON = { effects = { gradient = true } }

--- Runs `fn(screen)` against a fresh child Neovim and always closes it. Effects are on
--- unless `opts` say otherwise.
local function with(lines, colorscheme, opts, fn, lang)
  local screen = F.open(lines, colorscheme, vim.tbl_deep_extend('force', EFFECTS_ON, opts or {}), lang)
  local ok, err = xpcall(fn, debug.traceback, screen)
  screen:close()
  if not ok then
    error(err, 0)
  end
end

local function each_channel_decreases(colors)
  for i = 2, #colors do
    local r1, g1, b1 = F.channels(colors[i - 1])
    local r2, g2, b2 = F.channels(colors[i])
    assert(r2 < r1 and g2 < g1 and b2 < b1, ('%s does not fade from %s'):format(F.hex(colors[i]), F.hex(colors[i - 1])))
  end
end

return {
  {
    'Rainy Noir keywords fade along the Headlights gradient',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        local colors = F.fgs(screen, 0, 0, 4)
        F.eq(HEADLIGHTS, colors[1], 'first character takes the first stop')
        each_channel_decreases(colors)
      end)
    end,
  },
  {
    'effects leave cell backgrounds alone',
    function()
      for _, colorscheme in ipairs({ 'vscode-black', 'christmas-night', 'rainy-noir', 'neon-overdrive', 'habamax' }) do
        with(CODE, colorscheme, nil, function(screen)
          local backgrounds = {}
          for col = 0, 25 do
            backgrounds[col] = F.bg(screen, 0, col, 'none')
          end
          F.run(screen, 'BlackModern disable')
          for col = 0, 25 do
            F.eq(F.bg(screen, 0, col, 'none'), backgrounds[col], ('%s column %d'):format(colorscheme, col))
          end
        end)
      end
    end,
  },
  {
    'warnings suppress effects and errors use the Neon Sign style',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua([[
          local ns = vim.api.nvim_create_namespace('test')
          vim.diagnostic.set(ns, 0, {
            { lnum = 0, col = 0, end_col = 5, severity = vim.diagnostic.severity.WARN, message = 'w' },
            { lnum = 0, col = 15, end_col = 20, severity = vim.diagnostic.severity.ERROR, message = 'e' },
          })
          vim.cmd('redraw!')
        ]])
        for col = 0, 4 do
          F.eq(HEADLIGHTS, F.fg(screen, 0, col), 'warning keeps the syntax color')
        end
        F.eq(0xE0726E, F.fg(screen, 0, 15), 'error starts at the Neon Sign stop')
      end)
    end,
  },
  {
    'Neon Overdrive keywords use Synthwave',
    function()
      with(CODE, 'neon-overdrive', nil, function(screen)
        F.eq(0xFF2E97, F.fg(screen, 0, 0), 'Synthwave first stop')
        local _, g_last = F.channels(F.fg(screen, 0, 4))
        assert(g_last > 0x2E, 'gradient moves toward #ff8a3d')
      end)
    end,
  },
  {
    'effects are off by default and their engine is not loaded',
    function()
      local keywords = {
        ['vscode-black'] = 0x47A2ED,
        ['christmas-night'] = 0xF25563,
        ['rainy-noir'] = 0xE6E8EA,
        ['neon-overdrive'] = 0xFF2E97,
      }
      for colorscheme, keyword in pairs(keywords) do
        with(CODE, colorscheme, { effects = { gradient = false } }, function(screen)
          for col = 0, 4 do
            F.eq(keyword, F.fg(screen, 0, col), colorscheme .. ' keeps the keyword color')
          end
          F.eq('none', screen:lua("return package.loaded['black-modern.effects'] and 'loaded' or 'none'"), 'engine')
        end)
      end
    end,
  },
  {
    ':BlackModern enables the gradient in a theme of another plugin without setup()',
    function()
      local screen = F.open(CODE, 'habamax')
      local keyword = F.fg(screen, 0, 0)
      F.eq(keyword, F.fg(screen, 0, 4), 'plain keyword')
      F.run(screen, 'BlackModern enable gradient')
      assert(F.fg(screen, 0, 4) ~= keyword, 'gradient on')
      F.run(screen, 'BlackModern toggle')
      F.eq(keyword, F.fg(screen, 0, 4), 'toggle turns the gradient off')
      F.run(screen, 'BlackModern toggle')
      assert(F.fg(screen, 0, 4) ~= keyword, 'toggle turns the gradient on')
      screen:close()
    end,
  },
  {
    'VSCode Black derives effects from its syntax colors',
    function()
      with(CODE, 'vscode-black', nil, function(screen)
        F.eq(0x47A2ED, F.fg(screen, 0, 0), 'hue-shift gradient starts at the syntax color')
        assert(F.fg(screen, 0, 4) ~= 0x47A2ED, 'hue-shift gradient changes the color')
      end)
    end,
  },
  {
    'Christmas Night presets select which tokens get gradients',
    function()
      with(CODE, 'christmas-night', { effects = { preset = 'pine' } }, function(screen)
        for col = 0, 4 do
          F.eq(0xF25563, F.fg(screen, 0, col), 'keyword keeps its color under Pine')
        end
        F.eq(0x52B788, F.fg(screen, 1, 9), 'string starts at the Pine stop')
        F.run(screen, 'BlackModern preset christmas')
        assert(F.fg(screen, 0, 4) ~= 0xF25563, 'Candy Cane gradient with the default preset')
      end)
    end,
  },
  {
    ':BlackModern switches effects off and on',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        local last = F.fg(screen, 0, 4)
        F.run(screen, 'BlackModern disable')
        F.eq(HEADLIGHTS, F.fg(screen, 0, 4), 'effects off')
        F.run(screen, 'BlackModern enable')
        F.eq(last, F.fg(screen, 0, 4), 'effects back on')
      end)
    end,
  },
  {
    ':BlackModern can be chained with |',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        F.run(screen, 'BlackModern enable | BlackModern disable')
        F.eq(HEADLIGHTS, F.fg(screen, 0, 4), 'the second command turns the gradient off')
      end)
    end,
  },
  {
    'edits re-render changed rows',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua([[
          vim.api.nvim_buf_set_lines(0, 0, 1, false, { 'x = greet()' })
          vim.cmd('redraw!')
        ]])
        assert(F.fg(screen, 0, 0) ~= HEADLIGHTS, 'variable is not styled as a keyword')
        F.eq(0xE0C08A, F.fg(screen, 0, 4), 'new call gets the function gradient')
      end)
    end,
  },
  {
    'lines longer than max_columns are skipped',
    function()
      with(CODE, 'rainy-noir', { effects = { max_columns = 20 } }, function(screen)
        F.eq(HEADLIGHTS, F.fg(screen, 0, 4), 'long line untouched')
        assert(F.fg(screen, 2, 2) ~= HEADLIGHTS, 'short line keeps effects')
      end)
    end,
  },
  {
    'rows far from the top render after jumping',
    function()
      local lines = {}
      for i = 1, 400 do
        lines[i] = ('local value%d = %d'):format(i, i)
      end
      with(lines, 'rainy-noir', nil, function(screen)
        F.run(screen, 'normal! 300Gzt')
        assert(screen:line(0):find('^local value300'), screen:line(0))
        assert(F.fg(screen, 0, 4) ~= HEADLIGHTS, 'keyword fades at row 300')
        F.eq(0x8FA6BC, F.fg(screen, 0, 17), 'number keeps the Drizzle first stop')
      end)
    end,
  },
  {
    'injected languages get effects',
    function()
      local markdown = { '# Title', '', '```lua', 'local x = 1', '```' }
      with(markdown, 'rainy-noir', nil, function(screen)
        F.eq(HEADLIGHTS, F.fg(screen, 3, 0), 'keyword inside the code block')
        assert(F.fg(screen, 3, 4) ~= HEADLIGHTS, 'injected keyword fades')
      end, 'markdown')
    end,
  },
  {
    'injected captures stay inside the injection ranges',
    function()
      local markdown = { '> quoted `inline', '> code` and [a long', '> link](https://x.y) end' }
      with(markdown, 'rainy-noir', nil, function(screen)
        local quote, code = F.fg(screen, 1, 0), F.fg(screen, 1, 2)
        F.run(screen, 'BlackModern disable')
        F.eq(F.fg(screen, 1, 0), quote, 'block quote marker keeps its color')
        assert(F.fg(screen, 1, 2) ~= code, 'inline code still gets a gradient')
      end, 'markdown')
    end,
  },
  {
    'the gradient covers LSP semantic token colors',
    function()
      with(CODE, 'neon-overdrive', nil, function(screen)
        screen:lua([[
          vim.api.nvim_set_hl(0, 'TestSemanticToken', { fg = '#00ff00' })
          local ns = vim.api.nvim_create_namespace('test')
          vim.api.nvim_buf_set_extmark(0, ns, 0, 0, { end_col = 5, hl_group = 'TestSemanticToken', priority = 125 })
          vim.cmd('redraw!')
        ]])
        F.eq(0xFF2E97, F.fg(screen, 0, 0), 'first character takes the Synthwave stop')
      end)
    end,
  },
  {
    'error styling follows edits until diagnostics are published again',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua([[
          local ns = vim.api.nvim_create_namespace('test')
          vim.diagnostic.set(ns, 0, {
            { lnum = 1, col = 2, end_col = 8, severity = vim.diagnostic.severity.ERROR, message = 'e' },
          })
          vim.api.nvim_buf_set_lines(0, 0, 0, false, { '-- inserted' })
          vim.cmd('redraw!')
        ]])
        assert(F.fg(screen, 1, 2) ~= 0xE0726E, 'the line moved into the old position has no error')
        F.eq(0xE0726E, F.fg(screen, 2, 2), 'the error moved down with its line')
        F.run(screen, 'BlackModern preset pine')
        F.eq(0xE0726E, F.fg(screen, 2, 2), 'the error survives recomputing every row')
        screen:lua("vim.api.nvim_buf_set_text(0, 2, 0, 2, 0, { '  ' }); vim.cmd('redraw!')")
        F.eq(0xE0726E, F.fg(screen, 2, 4), 'the error follows text inserted before it')
      end)
    end,
  },
  {
    'diagnostics published under a scheme that ignores them apply after switching back',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua([[
          local ns = vim.api.nvim_create_namespace('test')
          local error = vim.diagnostic.severity.ERROR
          vim.diagnostic.set(ns, 0, { { lnum = 0, col = 15, end_col = 20, severity = error, message = 'e' } })
          vim.cmd.colorscheme('christmas-night')
          vim.diagnostic.set(ns, 0, { { lnum = 1, col = 2, end_col = 8, severity = error, message = 'e' } })
          vim.cmd.colorscheme('rainy-noir')
          vim.cmd('redraw!')
        ]])
        F.eq(0xE0C08A, F.fg(screen, 0, 15), 'the fixed error is gone')
        F.eq(0xE0726E, F.fg(screen, 1, 2), 'the new error is styled')
      end)
    end,
  },
  {
    'load() switches effects without a ColorScheme event',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua("require('black-modern').load('neon-overdrive'); vim.cmd('redraw!')")
        F.eq(0xFF2E97, F.fg(screen, 0, 0), 'Synthwave first stop')
        assert(F.fg(screen, 0, 4) ~= 0xFF2E97, 'keyword fades')
      end)
    end,
  },
  {
    'edits above and inside injections keep their effects current',
    function()
      local markdown = { '# Title', '', '```lua', 'local x = 1', '```' }
      with(markdown, 'rainy-noir', nil, function(screen)
        F.run(screen, "call append(0, ['intro', ''])")
        F.eq(HEADLIGHTS, F.fg(screen, 5, 0), 'moved keyword keeps its gradient')
        F.run(screen, "call setline(6, 'x = greet()')")
        assert(F.fg(screen, 5, 0) ~= HEADLIGHTS, 'variable is not styled as a keyword')
        F.eq(0xE0C08A, F.fg(screen, 5, 4), 'new call gets the function gradient')
      end, 'markdown')
    end,
  },
  {
    'neighbouring pages are rendered while idle',
    function()
      local lines = {}
      for i = 1, 400 do
        lines[i] = ('local value%d = %d'):format(i, i)
      end
      with(lines, 'rainy-noir', nil, function(screen)
        screen:lua([[
          local Scanner = require('black-modern.effects.scanner')
          local collect = Scanner.collect
          _G.scans = 0
          function Scanner.collect(...)
            _G.scans = _G.scans + 1
            return collect(...)
          end
          vim.cmd('normal! 200Gzt')
          vim.cmd('redraw')
          vim.wait(60)
          _G.scans = 0
        ]])
        F.run(screen, 'exe "normal! \\<C-f>"')
        F.eq(0, screen:lua('return _G.scans'), 'scans for the next page')
        assert(F.fg(screen, 0, 4) ~= HEADLIGHTS, 'keyword on the next page fades')
        F.run(screen, 'normal! 200Gzt')
        F.run(screen, 'exe "normal! \\<C-b>"')
        F.eq(0, screen:lua('return _G.scans'), 'scans for the previous page')
      end)
    end,
  },
  {
    'injections parsed after prefetching get effects',
    function()
      local markdown = {}
      for _ = 1, 40 do
        vim.list_extend(markdown, { '# Title', '', '```lua', 'local x = 1', '```', '' })
      end
      local screen = F.open({ '' }, 'rainy-noir', EFFECTS_ON, 'markdown')
      screen:lua("vim.api.nvim_buf_set_lines(0, 0, -1, false, ...); vim.cmd('redraw!'); vim.wait(60)", markdown)
      F.run(screen, 'normal! 19Gzt')
      F.eq('local x = 1', vim.trim(screen:line(3)), 'code row')
      F.eq(HEADLIGHTS, F.fg(screen, 3, 0), 'injected keyword starts the gradient')
      assert(F.fg(screen, 3, 4) ~= HEADLIGHTS, 'injected keyword fades')
      screen:close()
    end,
  },
  {
    'closing a buffer or disabling effects cancels prefetching',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        local message = screen:lua([[
          vim.v.errmsg = ''
          vim.cmd('redraw!')
          vim.cmd('BlackModern disable')
          vim.wait(60)
          vim.cmd('BlackModern enable')
          vim.cmd('redraw! | noautocmd bwipeout!')
          vim.wait(60)
          return vim.v.errmsg
        ]])
        F.eq('', message, 'errors')
      end)
    end,
  },
}
