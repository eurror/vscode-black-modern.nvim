-- Rainy Noir: resources/theme/rainy-noir/*.{xml,json} and SemanticPalette.RAINY_NOIR.
---@type BlackModern.Palette
return {
  name = 'rainy-noir',
  ui = {
    bg = '#0f1113',
    panel = '#0b0c0e',
    gutter = '#0f1113',
    fg = '#c9cdd1',
    fg_dim = '#737a81',
    fg_info = '#aeb4ba',
    cursor = '#8a939c',
    cursorline = '#16191c',
    line_nr = '#3e444a',
    indent = '#1d2125',
    selection = '#262b30',
    selection_inactive = '#1d2125',
    accent = '#8a939c',
  },
  syntax = {
    text = '#c9cdd1',
    keyword = '#e6e8ea',
    constant = '#d8dce0',
    string = '#8e9aa6',
    func = '#c9a66b',
    type = '#a9b4be',
    number = '#8fa6bc',
    parameter = '#aeb4ba',
    comment = '#5e666e',
    annotation = '#7a838c',
  },
  diag = {
    error = '#d05c5a',
    warning = '#a8946a',
  },
  git = {
    added = '#8fa6bc',
    changed = '#c9a66b',
    removed = '#d05c5a',
  },
  styles = {
    keyword = { bold = true },
    constant = { bold = true },
    parameter = { italic = true },
    comment = { italic = true },
    annotation = { italic = true },
  },
  effects = {
    styles = {
      -- Headlights
      keyword = { stops = { '#e6e8ea', '#8e9aa6' }, glow = 0x26, radius = 12 },
      -- Streetlamp
      func = { stops = { '#e0c08a', '#9c7e52' }, glow = 0x4D, radius = 24 },
      -- Fog
      type = { stops = { '#a9b4be', '#7a8794' } },
      -- Drizzle
      number = { stops = { '#8fa6bc', '#8e9aa6' } },
      string = { stops = { '#8fa6bc', '#8e9aa6' } },
    },
    -- Neon Sign
    error = { stops = { '#e0726e', '#d05c5a' }, glow = 0x59, radius = 24 },
  },
}
