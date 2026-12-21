-- Neon Overdrive: resources/theme/neon-overdrive/*.{xml,json} and SemanticPalette.NEON_OVERDRIVE.
---@type BlackModern.Palette
return {
  name = "neon-overdrive",
  ui = {
    bg = "#0d0b1a",
    panel = "#090714",
    gutter = "#090714",
    fg = "#e4e1f5",
    fg_dim = "#4b4470",
    fg_info = "#c77dff",
    cursor = "#ff2e97",
    cursorline = "#15112a",
    line_nr = "#4b4470",
    indent = "#1e1836",
    selection = "#2a1f4d",
    selection_inactive = "#1e1836",
    accent = "#ff2e97",
  },
  syntax = {
    text = "#e4e1f5",
    keyword = "#ff2e97",
    constant = "#39ff88",
    func = "#00e5ff",
    string = "#fcee0a",
    type = "#c77dff",
    number = "#ff7b54",
    parameter = "#ff9ec7",
    annotation = "#8c7bff",
    comment = "#6c6590",
  },
  diag = {
    error = "#ff3b3b",
    warning = "#ffb000",
  },
  git = {
    added = "#39ff88",
    changed = "#00e5ff",
    removed = "#ff3b3b",
  },
  styles = {
    keyword = { bold = true },
    constant = { bold = true },
    parameter = { italic = true },
    comment = { italic = true },
    annotation = { italic = true },
  },
  effects = {
    kind = "semantic",
    styles = {
      -- Synthwave
      keyword = { color = "keyword", stops = { "#ff2e97", "#ff8a3d" }, glow = { "#ff2e97", 0xB3 }, radius = 12 },
      -- Ice Hack
      func = { color = "func", stops = { "#00e5ff", "#b48cff" }, glow = { "#00e5ff", 0x99 }, radius = 12 },
      -- Toxic
      constant = { color = "constant", stops = { "#39ff88", "#fcee0a" }, glow = { "#39ff88", 0x80 }, radius = 12 },
      -- Voltage
      string = { color = "string", stops = { "#fcee0a", "#ff9e40" }, glow = { "#fcee0a", 0x66 }, radius = 12 },
      -- Plasma
      type = { color = "type", stops = { "#c77dff", "#ff5cc8" }, glow = { "#c77dff", 0x80 }, radius = 12 },
      error = { color = "error", glow = { "#ff3b3b", 0xB3 }, radius = 12 },
    },
  },
}
