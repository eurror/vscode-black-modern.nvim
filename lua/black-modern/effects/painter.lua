--- Turns one line's colors into decorations: each word gets a per-character gradient and
--- a glow behind it that fades over neighbouring cells.
local NONE = require('black-modern.effects.strategy').NONE

local byte, floor = string.byte, math.floor

--- Above tree-sitter (100) and LSP semantic tokens (125), below diagnostics (150).
local GRADIENT_PRIORITY = 130
--- Glow only sets a background; halo cells further away get lower priorities.
local GLOW_PRIORITY = 120
--- Column color marker for text without a syntax color.
local NORMAL = -1

--- Shared result for rows without decorations; never mutated.
---@type number[]
local EMPTY = {}

---@param b integer
local function is_space(b)
  return b == 32 or (b >= 9 and b <= 13)
end

--- Single-byte, single-cell character that a glow halo may tint.
---@param b? integer
local function is_cell(b)
  return b ~= nil and b >= 32 and b < 0x7F
end

---@param out number[]
local function push(out, start_col, end_col, hl, priority)
  local n = #out
  out[n + 1], out[n + 2], out[n + 3], out[n + 4] = start_col, end_col, hl, priority
end

---@class BlackModern.Painter
---@field private strategy BlackModern.Strategy
---@field private normal integer
---@field private steps integer
---@field max_columns integer
---@field private rgb integer[] Scratch: color per byte.
---@field private tok integer[] Scratch: id of the span that colored each byte.
---@field private diag integer[] Scratch: diagnostic kind per byte.
local Painter = {}
Painter.__index = Painter
Painter.EMPTY = EMPTY

---@param profile BlackModern.Profile
---@return BlackModern.Painter
function Painter.new(profile)
  return setmetatable({
    strategy = profile.strategy,
    normal = profile.normal_fg,
    steps = profile.steps,
    max_columns = profile.max_columns,
    rgb = {},
    tok = {},
    diag = {},
  }, Painter)
end

--- Paints spans in ascending priority; within a priority later spans win, as in Neovim.
---@private
---@param spans number[]
---@param n integer
function Painter:fill_spans(spans, n)
  local rgb, tok = self.rgb, self.tok
  local current = math.huge
  for i = 4, #spans, 4 do
    current = math.min(current, spans[i])
  end
  while current ~= math.huge do
    local next_priority = math.huge
    for i = 1, #spans, 4 do
      local priority = spans[i + 3]
      if priority == current then
        local color, last = spans[i + 2], math.min(spans[i + 1], n)
        for col = spans[i] + 1, last do
          rgb[col], tok[col] = color, i
        end
      elseif priority > current and priority < next_priority then
        next_priority = priority
      end
    end
    current = next_priority
  end
end

---@private
---@param diags number[]
---@param n integer
function Painter:fill_diagnostics(diags, n)
  local diag = self.diag
  for i = 1, #diags, 3 do
    local kind = diags[i + 2]
    for col = diags[i] + 1, math.min(diags[i + 1], n) do
      if kind > diag[col] then
        diag[col] = kind
      end
    end
  end
end

--- Gradient across the characters of `line[s, e)` (1-based bytes); character i of L takes
--- the color at i / L, as IntelliJ samples each glyph at its left edge. Every character is
--- covered, so the gradient also hides LSP semantic token colors below it.
---@private
function Painter:gradient(out, line, s, e, hl)
  local ascii, chars = true, e - s
  for i = s, e - 1 do
    if byte(line, i) >= 0x80 then
      ascii = false
      break
    end
  end
  if not ascii then
    chars = 0
    for i = s, e - 1 do
      local b = byte(line, i)
      if b < 0x80 or b >= 0xC0 then
        chars = chars + 1
      end
    end
  end
  local scale = (self.steps - 1) / chars
  local index, pos, run_start, run_hl = 0, s, s, nil
  while pos < e do
    local next_pos = pos + 1
    if not ascii then
      while next_pos < e and byte(line, next_pos) >= 0x80 and byte(line, next_pos) < 0xC0 do
        next_pos = next_pos + 1
      end
    end
    local level_hl = hl[floor(index * scale + 0.5) + 1]
    if level_hl ~= run_hl then
      if run_hl then
        push(out, run_start - 1, pos - 1, run_hl, GRADIENT_PRIORITY)
      end
      run_start, run_hl = pos, level_hl
    end
    index, pos = index + 1, next_pos
  end
  if run_hl then
    push(out, run_start - 1, e - 1, run_hl, GRADIENT_PRIORITY)
  end
end

--- Glow behind `line[s, e)` plus a halo that stops at tabs and multi-byte characters.
---@private
function Painter:glow(out, line, s, e, glow_hl)
  push(out, s - 1, e - 1, glow_hl[1], GLOW_PRIORITY)
  local left_open, right_open = true, true
  for k = 1, #glow_hl - 1 do
    local left, right = s - k, e - 1 + k
    left_open = left_open and left >= 1 and is_cell(byte(line, left))
    right_open = right_open and is_cell(byte(line, right))
    if left_open then
      push(out, left - 1, left, glow_hl[k + 1], GLOW_PRIORITY - k)
    end
    if right_open then
      push(out, right - 1, right, glow_hl[k + 1], GLOW_PRIORITY - k)
    end
  end
end

--- Builds decorations as a flat list of `start_col, end_col, hl_id, priority`.
---@param line string
---@param spans number[] Flat `start_col, end_col, rgb, priority` from the scanner.
---@param diags? number[] Flat `start_col, end_col, kind` for this row.
---@return number[]
function Painter:paint(line, spans, diags)
  local n = #line
  if n == 0 or n > self.max_columns then
    return EMPTY
  end
  local rgb, tok, diag = self.rgb, self.tok, self.diag
  for col = 1, n do
    rgb[col], tok[col], diag[col] = NORMAL, 0, NONE
  end
  self:fill_spans(spans, n)
  if diags then
    self:fill_diagnostics(diags, n)
  end

  local out, strategy, col = {}, self.strategy, 1
  while col <= n do
    if is_space(byte(line, col)) then
      col = col + 1
    else
      local t, d = tok[col], diag[col]
      local e = col + 1
      while e <= n and tok[e] == t and diag[e] == d and not is_space(byte(line, e)) do
        e = e + 1
      end
      local color = rgb[col] == NORMAL and self.normal or rgb[col]
      local style = strategy:style_for(color, d)
      if style then
        if style.gradient_hl then
          self:gradient(out, line, col, e, style.gradient_hl)
        end
        if style.glow_hl then
          self:glow(out, line, col, e, style.glow_hl)
        end
      end
      col = e
    end
  end
  return #out > 0 and out or EMPTY
end

return Painter
