## Neovim

### Installation

```lua
-- lazy.nvim
{
  'eurror/vscode-black-modern.nvim',
  lazy = false,
  priority = 1000,
  config = function()
    require('black-modern').setup({ effects = { gradient = true } }) -- optional, off by default
    vim.cmd.colorscheme('rainy-noir')
  end,
}
```

The gradient works in every colorscheme, including those of other plugins.
`:BlackModern enable|disable|toggle` switches it at runtime and `:BlackModern preset {id}` selects
the Christmas Night preset. `:checkhealth black-modern` checks the setup. Options, the Lua API, performance notes and
limitations are documented in `:help black-modern` (`doc/black-modern.txt`).

### Glow in kitty

Neovim can only color whole cells, so the glow around the letters is a shader for kitty 0.49 or newer. It needs the
`slangc` compiler (package `shader-slang` on Arch Linux). Add to `kitty.conf`:

```conf
custom_shaders ~/.local/share/nvim/lazy/vscode-black-modern.nvim/kitty/black-modern-glow.pipeline
map kitty_mod+f9 shader_event black-modern-glow
```

The mapping turns the glow off and on. Tuning is described in `:help black-modern-glow`.

### Implementation

Effects are drawn by a single decoration provider with ephemeral extmarks for the rows being redrawn only, from a
per-row cache that edits shift and reparses invalidate selectively, so large files and scrolling stay responsive.

Tests run a child Neovim with an attached UI and check the rendered colors; the benchmark compares redraw times with
effects on and off:

```sh
nvim --headless --clean -l tests/run.lua
nvim --headless --clean -l tests/bench.lua 100000 neon-overdrive
nvim --headless --clean -l tests/bench.lua 40000 neon-overdrive markdown
```
