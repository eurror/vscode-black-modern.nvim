--- Collects tree-sitter capture spans that set a foreground color, row by row.
local DEFAULT_PRIORITY = vim.hl and vim.hl.priorities.treesitter or 100
local MAX_COL = 2 ^ 31

local max, min = math.max, math.min

---@class BlackModern.ScannerEntry
---@field query vim.treesitter.Query
---@field colors table<integer, integer|false> Foreground per capture id.

---@class BlackModern.Scanner
---@field private entries table<string, BlackModern.ScannerEntry|false>
local Scanner = {}
Scanner.__index = Scanner

---@return BlackModern.Scanner
function Scanner.new()
  return setmetatable({ entries = {} }, Scanner)
end

--- Capture colors come from highlight groups; call this on |ColorScheme|.
function Scanner:reset()
  self.entries = {}
end

---@param lang string
---@return BlackModern.ScannerEntry?
function Scanner:entry(lang)
  local entry = self.entries[lang]
  if entry == nil then
    local ok, query = pcall(vim.treesitter.query.get, lang, 'highlights')
    entry = false
    if ok and query then
      local colors = {}
      for id, name in ipairs(query.captures) do
        -- `link = false` resolves links and the `@a.b.lang` -> `@a.b` -> `@a` fallback.
        local info = name:sub(1, 1) ~= '_'
          and vim.api.nvim_get_hl(0, { name = '@' .. name .. '.' .. lang, link = false })
        colors[id] = info and info.fg or false
      end
      entry = { query = query, colors = colors }
    end
    self.entries[lang] = entry
  end
  return entry or nil
end

--- `(r1, c1)` is before `(r2, c2)`.
local function before(r1, c1, r2, c2)
  return r1 < r2 or (r1 == r2 and c1 < c2)
end

--- Included ranges of a tree that touch rows [srow, erow). Injected trees cover only parts
--- of the buffer (e.g. not the `>` of a markdown block quote around inline code).
---@param tstree TSTree
---@return Range4[]
local function regions(tstree, srow, erow)
  local result = {}
  for _, range in ipairs(tstree:included_ranges(false)) do
    if range[1] < erow and range[3] >= srow then
      result[#result + 1] = range
    end
  end
  return result
end

--- Appends `[sr:sc, er:ec)` split by row, restricted to rows [srow, erow).
local function push_rows(spans, srow, erow, sr, sc, er, ec, rgb, priority)
  for row = max(sr, srow), min(er, erow - 1) do
    local s = row == sr and sc or 0
    local e = row == er and ec or MAX_COL
    if e > s then
      local list = spans[row]
      local n = #list
      list[n + 1], list[n + 2], list[n + 3], list[n + 4] = s, e, rgb, priority
    end
  end
end

--- Appends `start_col, end_col, rgb, priority` to `spans[row]` for every colored capture
--- in rows [srow, erow). Spans are in tree-sitter precedence order within a priority.
---@param parser vim.treesitter.LanguageTree
---@param buf integer
---@param srow integer
---@param erow integer Exclusive.
---@param spans table<integer, number[]> Pre-created list per row.
function Scanner:collect(parser, buf, srow, erow, spans)
  parser:for_each_tree(function(tstree, ltree)
    if not tstree then
      return
    end
    local root = tstree:root()
    local root_srow, _, root_erow = root:range()
    if root_srow >= erow or root_erow < srow then
      return
    end
    local entry = self:entry(ltree:lang())
    if not entry then
      return
    end
    local colors, ranges = entry.colors, regions(tstree, srow, erow)
    for id, node, metadata in entry.query:iter_captures(root, buf, srow, erow) do
      local rgb = colors[id]
      if rgb then
        local meta = metadata[id]
        local sr, sc, er, ec
        if meta and (meta.range or meta.offset) then
          local range = vim.treesitter.get_range(node, buf, meta)
          sr, sc, er, ec = range[1], range[2], range[4], range[5]
        else
          sr, sc, er, ec = node:range()
        end
        local priority = tonumber(metadata.priority or meta and meta.priority) or DEFAULT_PRIORITY
        for i = 1, #ranges do
          local range = ranges[i]
          local r1, c1, r2, c2 = sr, sc, er, ec
          if before(r1, c1, range[1], range[2]) then
            r1, c1 = range[1], range[2]
          end
          if before(range[3], range[4], r2, c2) then
            r2, c2 = range[3], range[4]
          end
          if before(r1, c1, r2, c2) then
            push_rows(spans, srow, erow, r1, c1, r2, c2, rgb, priority)
          end
        end
      end
    end
  end)
end

return Scanner
