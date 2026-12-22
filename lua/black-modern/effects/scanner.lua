--- Collects tree-sitter capture spans that set a foreground color, row by row.
local Ranges = require('black-modern.effects.ranges')
local Trees = require('black-modern.effects.trees')

local DEFAULT_PRIORITY = vim.hl and vim.hl.priorities.treesitter or 100

local max, min = math.max, math.min
local before, columns = Ranges.before, Ranges.columns

---@class BlackModern.ScannerEntry
---@field query vim.treesitter.Query
---@field colors table<integer, integer|false> Foreground per capture id, resolved on first use.

---@class BlackModern.Scanner
---@field private entries table<string, BlackModern.ScannerEntry|false>
local Scanner = {}
Scanner.__index = Scanner

---@return BlackModern.Scanner
function Scanner.new()
  return setmetatable({ entries = {} }, Scanner)
end

---@param name string
---@param lang string
---@return integer|false
local function capture_color(name, lang)
  if name:sub(1, 1) == '_' then
    return false
  end
  -- `link = false` resolves links and the `@a.b.lang` -> `@a.b` -> `@a` fallback.
  return vim.api.nvim_get_hl(0, { name = '@' .. name .. '.' .. lang, link = false }).fg or false
end

---@param lang string
---@return BlackModern.ScannerEntry|false entry false when the language has no highlights query.
local function create_entry(lang)
  local ok, query = pcall(vim.treesitter.query.get, lang, 'highlights')
  if not ok or not query then
    return false
  end
  local colors = setmetatable({}, {
    __index = function(colors, id)
      local color = capture_color(query.captures[id], lang)
      colors[id] = color
      return color
    end,
  })
  return { query = query, colors = colors }
end

---@private
---@param lang string
---@return BlackModern.ScannerEntry|false
function Scanner:entry(lang)
  local entry = self.entries[lang]
  if entry == nil then
    entry = create_entry(lang)
    self.entries[lang] = entry
  end
  return entry
end

--- Appends `[sr:sc, er:ec)` split by row, restricted to rows [srow, erow).
local function push_rows(spans, srow, erow, sr, sc, er, ec, rgb, priority)
  for row = max(sr, srow), min(er, erow - 1) do
    local s, e = columns(row, sr, sc, er, ec)
    if e > s then
      local list = spans[row]
      local n = #list
      list[n + 1], list[n + 2], list[n + 3], list[n + 4] = s, e, rgb, priority
    end
  end
end

---@param node TSNode
---@param buf integer
---@param meta? vim.treesitter.query.TSMetadata
local function node_range(node, buf, meta)
  if meta and (meta.range or meta.offset) then
    local range = vim.treesitter.get_range(node, buf, meta)
    return range[1], range[2], range[4], range[5]
  end
  return node:range()
end

---@private
---@param tree BlackModern.VisibleTree
---@param buf integer
---@param srow integer
---@param erow integer Exclusive.
---@param spans table<integer, number[]>
function Scanner:collect_tree(tree, buf, srow, erow, spans)
  local entry = self:entry(tree.lang)
  if not entry then
    return
  end
  local colors, regions = entry.colors, tree.ranges
  for id, node, metadata in entry.query:iter_captures(tree.root, buf, srow, erow) do
    local rgb = colors[id]
    if rgb then
      local meta = metadata[id]
      local sr, sc, er, ec = node_range(node, buf, meta)
      local priority = tonumber(metadata.priority or meta and meta.priority) or DEFAULT_PRIORITY
      for i = 1, #regions do
        local region = regions[i]
        local r1, c1, r2, c2 = sr, sc, er, ec
        if before(r1, c1, region[1], region[2]) then
          r1, c1 = region[1], region[2]
        end
        if before(region[3], region[4], r2, c2) then
          r2, c2 = region[3], region[4]
        end
        if before(r1, c1, r2, c2) then
          push_rows(spans, srow, erow, r1, c1, r2, c2, rgb, priority)
        end
      end
    end
  end
end

--- Spans are in tree-sitter precedence order within a priority.
---@param parser vim.treesitter.LanguageTree
---@param buf integer
---@param srow integer
---@param erow integer Exclusive.
---@return table<integer, number[]> spans Flat `start_col, end_col, rgb, priority` per row.
function Scanner:collect(parser, buf, srow, erow)
  local spans = {}
  for row = srow, erow - 1 do
    spans[row] = {}
  end
  for _, tree in ipairs(Trees.visible(parser, srow, erow)) do
    self:collect_tree(tree, buf, srow, erow, spans)
  end
  return spans
end

return Scanner
