## Neovim

### Installation

```lua
-- lazy.nvim
{
  'eurror/vscode-black-modern.nvim',
  lazy = false,
  priority = 1000,
  config = function()
    require('black-modern').setup({ effects = { glow = true, gradient = true } }) -- optional, both are off by default
    vim.cmd.colorscheme('rainy-noir')
  end,
}
```

Glow and gradient work in every colorscheme, including those of other plugins.
`:BlackModern enable|disable|toggle [effects|glow|gradient]` switches them at runtime and `:BlackModern preset {id}` selects
the Christmas Night preset. `:checkhealth black-modern` checks the setup. Options, the Lua API, performance notes and
limitations are documented in `:help black-modern` (`doc/black-modern.txt`).

Effects are drawn by a single decoration provider with ephemeral extmarks for the rows being redrawn only, from a
per-row cache that edits shift and reparses invalidate selectively, so large files and scrolling stay responsive.

Tests run a child Neovim with an attached UI and check the rendered colors; the benchmark compares redraw times with
effects on and off:

```sh
nvim --headless --clean -l tests/run.lua
nvim --headless --clean -l tests/bench.lua 100000 neon-overdrive
nvim --headless --clean -l tests/bench.lua 40000 neon-overdrive markdown
```
