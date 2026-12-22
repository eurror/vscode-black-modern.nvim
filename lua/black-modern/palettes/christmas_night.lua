-- Christmas Night: resources/theme/christmas/*.{xml,json} and ChristmasGradientPresets.java.
---@type BlackModern.Palette
return {
  name = 'christmas-night',
  ui = {
    bg = '#0e1a15',
    panel = '#0a140f',
    gutter = '#0e1a15',
    fg = '#e8e4d9',
    fg_dim = '#8a9b90',
    fg_info = '#c9d2c9',
    cursor = '#f4d35e',
    cursorline = '#142319',
    line_nr = '#4a5e53',
    indent = '#1c2b23',
    selection = '#1f3a2c',
    selection_inactive = '#142319',
    accent = '#f4d35e',
  },
  syntax = {
    text = '#e8e4d9',
    keyword = '#f25563',
    string = '#7bc67e',
    func = '#f4d35e',
    type = '#8ecae6',
    number = '#ffb347',
    constant = '#ff8fa3',
    parameter = '#e0c9a6',
    comment = '#6b8a7a',
    annotation = '#c9a227',
  },
  diag = {
    error = '#ff4d5e',
    warning = '#ffc857',
  },
  git = {
    added = '#7bc67e',
    changed = '#f4d35e',
    removed = '#ff4d5e',
  },
  styles = {
    comment = { italic = true },
  },
  effects = {
    styles = {
      -- Candy Cane
      keyword = { preset = 'candy-cane', stops = { '#f25563', '#ffe5e9' }, glow = 0x66 },
      -- Golden Star
      func = { preset = 'golden-star', stops = { '#ffe38a', '#ff9f1c' }, glow = 0x80 },
      -- Pine
      string = { preset = 'pine', stops = { '#52b788', '#b7e4c7' } },
      -- Frost
      type = { preset = 'frost', stops = { '#8ecae6', '#e0f4ff' }, glow = 0x59 },
      -- Aurora
      constant = { preset = 'aurora', stops = { '#8ecae6', '#cdb4db' }, glow = 0x4D },
      number = { glow = 0x4D },
    },
  },
}
