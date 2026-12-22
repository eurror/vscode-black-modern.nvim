local F = require('fixture')

local CODE = {
  'local function greet(name)',
  '  return "hello " .. name',
  'end',
}
local RAINY_BG, NEON_BG, BLACK_BG, CHRISTMAS_BG = 0x0F1113, 0x0D0B1A, 0x000000, 0x0E1A15

local EFFECTS_ON = { effects = { glow = true, gradient = true } }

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
    'Rainy Noir keywords fade along the Headlights gradient with a glow',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        local colors = F.fgs(screen, 0, 0, 4)
        F.eq(0xE6E8EA, colors[1], 'first character takes the first stop')
        each_channel_decreases(colors)
        local glow = F.bg(screen, 0, 0, RAINY_BG)
        assert(glow ~= RAINY_BG, 'keyword has a glow')
        for col = 1, 4 do
          F.eq(glow, F.bg(screen, 0, col, RAINY_BG), 'uniform glow behind the word')
        end
        local halo = F.bg(screen, 0, 5, RAINY_BG)
        assert(halo ~= RAINY_BG and halo ~= glow, 'adjacent cell gets a fainter halo')
      end)
    end,
  },
  {
    'glow radius sets the halo width (24px Streetlamp spreads three cells)',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        F.eq(0xE0C08A, F.fg(screen, 0, 15), 'function name starts at the Streetlamp stop')
        local previous = F.bg(screen, 0, 19, RAINY_BG)
        for col = 20, 22 do
          local halo = F.bg(screen, 0, col, RAINY_BG)
          assert(halo ~= RAINY_BG and halo ~= previous, ('halo at column %d'):format(col))
          previous = halo
        end
        F.eq(RAINY_BG, F.bg(screen, 0, 23, RAINY_BG), 'halo ends after three cells')
      end)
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
          F.eq(0xE6E8EA, F.fg(screen, 0, col), 'warning keeps the syntax color')
          F.eq(RAINY_BG, F.bg(screen, 0, col, RAINY_BG), 'warning has no glow')
        end
        F.eq(0xE0726E, F.fg(screen, 0, 15), 'error starts at the Neon Sign stop')
        local r, g = F.channels(F.bg(screen, 0, 15, RAINY_BG))
        assert(r > g, 'error glow is red')
      end)
    end,
  },
  {
    'Neon Overdrive keywords use Synthwave with a magenta glow',
    function()
      with(CODE, 'neon-overdrive', nil, function(screen)
        F.eq(0xFF2E97, F.fg(screen, 0, 0), 'Synthwave first stop')
        local _, g_last = F.channels(F.fg(screen, 0, 4))
        assert(g_last > 0x2E, 'gradient moves toward #ff8a3d')
        local r, g, b = F.channels(F.bg(screen, 0, 0, NEON_BG))
        assert(r > g and b > g, 'magenta glow')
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
        with(CODE, colorscheme, { effects = { glow = false, gradient = false } }, function(screen)
          for col = 0, 4 do
            F.eq(keyword, F.fg(screen, 0, col), colorscheme .. ' keeps the keyword color')
            F.eq('none', F.bg(screen, 0, col, 'none'), colorscheme .. ' has no glow')
          end
          F.eq('none', screen:lua("return package.loaded['black-modern.effects'] and 'loaded' or 'none'"), 'engine')
        end)
      end
    end,
  },
  {
    ':BlackModern enables glow and gradient in a theme of another plugin without setup()',
    function()
      local screen = F.open(CODE, 'habamax')
      local keyword, background = F.fg(screen, 0, 0), F.bg(screen, 0, 0, 'none')
      F.eq(keyword, F.fg(screen, 0, 4), 'plain keyword')
      F.run(screen, 'BlackModern enable glow')
      F.eq(keyword, F.fg(screen, 0, 4), 'glow keeps the text color')
      assert(F.bg(screen, 0, 0, 'none') ~= background, 'keyword glows')
      F.run(screen, 'BlackModern toggle')
      F.eq(background, F.bg(screen, 0, 0, 'none'), 'toggle turns every effect off when one is on')
      F.run(screen, 'BlackModern toggle')
      assert(F.fg(screen, 0, 4) ~= keyword, 'toggle turns both effects on')
      assert(F.bg(screen, 0, 0, 'none') ~= background, 'toggle turns both effects on')
      screen:close()
    end,
  },
  {
    'VSCode Black derives effects from its syntax colors',
    function()
      with(CODE, 'vscode-black', nil, function(screen)
        F.eq(0x47A2ED, F.fg(screen, 0, 0), 'hue-shift gradient starts at the syntax color')
        assert(F.fg(screen, 0, 4) ~= 0x47A2ED, 'hue-shift gradient changes the color')
        assert(F.bg(screen, 0, 0, BLACK_BG) ~= BLACK_BG, 'glow in the text color')
        F.eq(BLACK_BG, F.bg(screen, 0, 5, BLACK_BG), 'a 6px glow has no halo')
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
        assert(F.bg(screen, 0, 0, CHRISTMAS_BG) ~= CHRISTMAS_BG, 'keyword still glows')
        F.eq(0x52B788, F.fg(screen, 1, 9), 'string starts at the Pine stop')
        F.run(screen, 'BlackModern preset christmas')
        assert(F.fg(screen, 0, 4) ~= 0xF25563, 'Candy Cane gradient with the default preset')
      end)
    end,
  },
  {
    ':BlackModern toggles glow and gradient separately',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        local glow = F.bg(screen, 0, 0, RAINY_BG)
        F.run(screen, 'BlackModern toggle gradient')
        F.eq(0xE6E8EA, F.fg(screen, 0, 4), 'gradient off')
        F.eq(glow, F.bg(screen, 0, 4, RAINY_BG), 'glow stays')
        F.run(screen, 'BlackModern disable')
        F.eq(RAINY_BG, F.bg(screen, 0, 0, RAINY_BG), 'effects off')
        F.run(screen, 'BlackModern enable')
        F.eq(glow, F.bg(screen, 0, 0, RAINY_BG), 'effects back on')
      end)
    end,
  },
  {
    ':BlackModern can be chained with |',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        F.run(screen, 'BlackModern disable glow | BlackModern disable gradient')
        F.eq(RAINY_BG, F.bg(screen, 0, 0, RAINY_BG), 'the first command turns glow off')
        F.eq(0xE6E8EA, F.fg(screen, 0, 4), 'the second command turns gradient off')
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
        F.eq(RAINY_BG, F.bg(screen, 0, 0, RAINY_BG), 'variable has no glow')
        F.eq(0xE0C08A, F.fg(screen, 0, 4), 'new call gets the function gradient')
      end)
    end,
  },
  {
    'lines longer than max_columns are skipped',
    function()
      with(CODE, 'rainy-noir', { effects = { max_columns = 20 } }, function(screen)
        F.eq(RAINY_BG, F.bg(screen, 0, 0, RAINY_BG), 'long line untouched')
        assert(F.bg(screen, 2, 0, RAINY_BG) ~= RAINY_BG, 'short line keeps effects')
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
        assert(F.bg(screen, 0, 0, RAINY_BG) ~= RAINY_BG, 'keyword glows at row 300')
        F.eq(0x8FA6BC, F.fg(screen, 0, 17), 'number keeps the Drizzle first stop')
      end)
    end,
  },
  {
    'injected languages get effects',
    function()
      local markdown = { '# Title', '', '```lua', 'local x = 1', '```' }
      with(markdown, 'rainy-noir', nil, function(screen)
        F.eq(0xE6E8EA, F.fg(screen, 3, 0), 'keyword inside the code block')
        assert(F.bg(screen, 3, 0, RAINY_BG) ~= RAINY_BG, 'injected keyword glows')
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
        F.run(screen, 'BlackModern toggle glow | BlackModern toggle glow')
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
    'glow_opacity only affects derived effects',
    function()
      with(CODE, 'christmas-night', { effects = { glow_opacity = 0 } }, function(screen)
        assert(F.bg(screen, 0, 0, CHRISTMAS_BG) ~= CHRISTMAS_BG, 'keyword still glows')
      end)
      with(CODE, 'vscode-black', { effects = { glow_opacity = 0 } }, function(screen)
        F.eq(BLACK_BG, F.bg(screen, 0, 0, BLACK_BG), 'derived glow is off')
      end)
    end,
  },
  {
    'load() switches effects without a ColorScheme event',
    function()
      with(CODE, 'rainy-noir', nil, function(screen)
        screen:lua("require('black-modern').load('neon-overdrive'); vim.cmd('redraw!')")
        F.eq(0xFF2E97, F.fg(screen, 0, 0), 'Synthwave first stop')
        assert(F.bg(screen, 0, 0, NEON_BG) ~= NEON_BG, 'keyword glows')
      end)
    end,
  },
  {
    'edits above and inside injections keep their effects current',
    function()
      local markdown = { '# Title', '', '```lua', 'local x = 1', '```' }
      with(markdown, 'rainy-noir', nil, function(screen)
        F.run(screen, "call append(0, ['intro', ''])")
        F.eq(0xE6E8EA, F.fg(screen, 5, 0), 'moved keyword keeps its gradient')
        F.run(screen, "call setline(6, 'x = greet()')")
        F.eq(RAINY_BG, F.bg(screen, 5, 0, RAINY_BG), 'variable has no glow')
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
        assert(F.bg(screen, 0, 0, RAINY_BG) ~= RAINY_BG, 'keyword on the next page glows')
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
      F.eq(0xE6E8EA, F.fg(screen, 3, 0), 'injected keyword starts the gradient')
      assert(F.bg(screen, 3, 0, RAINY_BG) ~= RAINY_BG, 'injected keyword glows')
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
