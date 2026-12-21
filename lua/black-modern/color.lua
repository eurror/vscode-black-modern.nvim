--- Pure color math. Colors are 24-bit integers (0xRRGGBB); rounding follows the
--- IntelliJ renderer (Java `Math.round` and `java.awt.Color` HSB conversion).
local M = {}

local floor, max, min = math.floor, math.max, math.min

--- Saturation below which hue shifting leaves a color unchanged.
local MIN_SATURATION = 0.08

local function round(x)
  return floor(x + 0.5)
end

local function split(rgb)
  return floor(rgb / 0x10000) % 0x100, floor(rgb / 0x100) % 0x100, rgb % 0x100
end

local function join(r, g, b)
  return r * 0x10000 + g * 0x100 + b
end

---@param hex string `#rrggbb`
---@return integer
function M.parse(hex)
  local value = type(hex) == "string" and hex:match("^#(%x%x%x%x%x%x)$")
  if not value then
    error(("black-modern: invalid color %q, expected #rrggbb"):format(tostring(hex)), 2)
  end
  return tonumber(value, 16)
end

---@param rgb integer
---@return string
function M.hex(rgb)
  return ("#%06x"):format(rgb)
end

--- Linear per-channel interpolation from `a` (t = 0) to `b` (t = 1).
---@param a integer
---@param b integer
---@param t number
---@return integer
function M.mix(a, b, t)
  local ar, ag, ab = split(a)
  local br, bg, bb = split(b)
  return join(round(ar + (br - ar) * t), round(ag + (bg - ag) * t), round(ab + (bb - ab) * t))
end

--- Color at `t` in [0, 1] along evenly spaced gradient stops.
---@param stops integer[]
---@param t number
---@return integer
function M.sample(stops, t)
  local last = #stops - 1
  local position = t * last
  local from = min(floor(position), last)
  local to = min(from + 1, last)
  return M.mix(stops[from + 1], stops[to + 1], position - from)
end

--- Composites `fg` with opacity `alpha` (0..1) over an opaque `bg`.
---@param fg integer
---@param bg integer
---@param alpha number
---@return integer
function M.blend(fg, bg, alpha)
  return M.mix(bg, fg, alpha)
end

---@param rgb integer
---@return number hue, number saturation, number brightness
local function to_hsb(rgb)
  local r, g, b = split(rgb)
  local cmax, cmin = max(r, g, b), min(r, g, b)
  local saturation = cmax == 0 and 0 or (cmax - cmin) / cmax
  if saturation == 0 then
    return 0, 0, cmax / 255
  end
  local span = cmax - cmin
  local rc, gc, bc = (cmax - r) / span, (cmax - g) / span, (cmax - b) / span
  local hue
  if r == cmax then
    hue = bc - gc
  elseif g == cmax then
    hue = 2 + rc - bc
  else
    hue = 4 + gc - rc
  end
  hue = hue / 6
  if hue < 0 then
    hue = hue + 1
  end
  return hue, saturation, cmax / 255
end

local function from_hsb(hue, saturation, brightness)
  local function byte(v)
    return floor(v * 255 + 0.5)
  end
  if saturation == 0 then
    local v = byte(brightness)
    return join(v, v, v)
  end
  local h = (hue - floor(hue)) * 6
  local f = h - floor(h)
  local p = brightness * (1 - saturation)
  local q = brightness * (1 - saturation * f)
  local t = brightness * (1 - saturation * (1 - f))
  local sector = floor(h)
  local r, g, b
  if sector == 0 then
    r, g, b = brightness, t, p
  elseif sector == 1 then
    r, g, b = q, brightness, p
  elseif sector == 2 then
    r, g, b = p, brightness, t
  elseif sector == 3 then
    r, g, b = p, q, brightness
  elseif sector == 4 then
    r, g, b = t, p, brightness
  else
    r, g, b = brightness, p, q
  end
  return join(byte(r), byte(g), byte(b))
end

--- Rotates the hue by `degrees`; nearly gray colors are returned unchanged.
---@param rgb integer
---@param degrees number
---@return integer
function M.shift_hue(rgb, degrees)
  local hue, saturation, brightness = to_hsb(rgb)
  if saturation < MIN_SATURATION then
    return rgb
  end
  hue = hue + degrees / 360
  return from_hsb(hue - floor(hue), saturation, brightness)
end

return M
