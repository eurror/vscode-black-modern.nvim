--- Builds highlight group definitions from a palette. Every theme shares this mapping;
--- palettes only provide colors, so a new theme needs no highlight code.
local Color = require("black-modern.color")

local M = {}

--- Optional roles fall back to required ones; resolved in order, so later entries may
--- reference earlier optional roles.
local SYNTAX_FALLBACKS = {
  { "keyword_control", "keyword" },
  { "operator", "text" },
  { "punctuation", "text" },
  { "variable", "text" },
  { "property", "text" },
  { "builtin", "keyword" },
  { "string_escape", "constant" },
  { "interface", "type" },
  { "module", "type" },
  { "method", "func" },
  { "doc_tag", "keyword" },
  { "tag", "type" },
  { "tag_attribute", "func" },
  { "heading", "func" },
  { "link", "type" },
  { "code", "string" },
}

--- Fills optional roles of a palette copy.
---@param palette BlackModern.Palette
---@return BlackModern.Palette
function M.resolve(palette)
  local p = vim.deepcopy(palette)
  local s, u, d = p.syntax, p.ui, p.diag
  for _, fallback in ipairs(SYNTAX_FALLBACKS) do
    s[fallback[1]] = s[fallback[1]] or s[fallback[2]]
  end
  s.todo = s.todo or "#a8c023"
  d.info = d.info or s.type
  d.hint = d.hint or u.fg_info
  u.match = u.match or Color.hex(Color.blend(Color.parse(u.fg), Color.parse(u.bg), 0.18))
  u.reference = u.reference or u.selection_inactive
  p.styles = p.styles or {}
  return p
end

---@param p BlackModern.Palette Palette resolved with `M.resolve`.
---@return table<string, vim.api.keyset.highlight>
function M.build(p)
  local u, s, d, g = p.ui, p.syntax, p.diag, p.git
  local bg = Color.parse(u.bg)

  --- Foreground of a syntax role with that role's font style.
  local function role(name, extra)
    return vim.tbl_extend("force", { fg = s[name] }, p.styles[name] or {}, extra or {})
  end

  local function tint(color, alpha)
    return Color.hex(Color.blend(Color.parse(color), bg, alpha))
  end

  return {
    -- Editor
    Normal = { fg = u.fg, bg = u.bg },
    NormalNC = { link = "Normal" },
    NormalFloat = { fg = u.fg, bg = u.panel },
    FloatBorder = { fg = u.indent, bg = u.panel },
    FloatTitle = { fg = u.accent, bg = u.panel, bold = true },
    FloatFooter = { link = "FloatTitle" },
    ColorColumn = { bg = u.cursorline },
    Conceal = { fg = u.fg_dim },
    Cursor = { fg = u.bg, bg = u.cursor },
    lCursor = { link = "Cursor" },
    CursorIM = { link = "Cursor" },
    TermCursor = { link = "Cursor" },
    CursorColumn = { bg = u.cursorline },
    CursorLine = { bg = u.cursorline },
    CursorLineNr = { fg = u.fg, bg = u.gutter, bold = true },
    LineNr = { fg = u.line_nr, bg = u.gutter },
    SignColumn = { bg = u.gutter },
    FoldColumn = { fg = u.line_nr, bg = u.gutter },
    Folded = { fg = u.fg_info, bg = u.cursorline },
    EndOfBuffer = { fg = u.bg },
    NonText = { fg = u.indent },
    Whitespace = { fg = u.indent },
    SpecialKey = { fg = u.indent },
    Directory = { fg = s.type },
    Title = { fg = s.heading, bold = true },
    ErrorMsg = { fg = d.error },
    WarningMsg = { fg = d.warning },
    MoreMsg = { fg = g.added },
    ModeMsg = { fg = u.fg, bold = true },
    MsgSeparator = { fg = u.indent, bg = u.panel },
    Question = { fg = s.func },
    Search = { fg = u.fg, bg = tint(s.func, 0.3) },
    IncSearch = { fg = u.bg, bg = u.accent },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = u.bg, bg = d.error },
    MatchParen = { bg = u.match, bold = true },
    Visual = { bg = u.selection },
    VisualNOS = { bg = u.selection_inactive },
    QuickFixLine = { bg = u.selection, bold = true },
    Pmenu = { fg = u.fg, bg = u.cursorline },
    PmenuSel = { bg = u.selection, bold = true },
    PmenuSbar = { bg = u.cursorline },
    PmenuThumb = { bg = u.line_nr },
    PmenuMatch = { fg = u.accent, bold = true },
    PmenuMatchSel = { fg = u.accent, bold = true },
    PmenuKind = { fg = s.type },
    PmenuExtra = { fg = u.fg_info },
    WildMenu = { link = "PmenuSel" },
    StatusLine = { fg = u.fg, bg = u.cursorline },
    StatusLineNC = { fg = u.fg_dim, bg = u.panel },
    TabLine = { fg = u.fg_dim, bg = u.panel },
    TabLineFill = { bg = u.panel },
    TabLineSel = { fg = u.fg, bg = u.bg, bold = true, underline = true, sp = u.accent },
    WinBar = { fg = u.fg, bg = u.bg, bold = true },
    WinBarNC = { fg = u.fg_dim, bg = u.bg },
    WinSeparator = { fg = u.indent },
    VertSplit = { link = "WinSeparator" },
    SpellBad = { undercurl = true, sp = d.error },
    SpellCap = { undercurl = true, sp = d.warning },
    SpellLocal = { undercurl = true, sp = d.info },
    SpellRare = { undercurl = true, sp = d.hint },
    DiffAdd = { bg = tint(g.added, 0.15) },
    DiffChange = { bg = tint(g.changed, 0.12) },
    DiffDelete = { fg = tint(g.removed, 0.6), bg = tint(g.removed, 0.15) },
    DiffText = { bg = tint(g.changed, 0.3) },
    Added = { fg = g.added },
    Changed = { fg = g.changed },
    Removed = { fg = g.removed },
    SnippetTabstop = { bg = u.selection_inactive },

    -- Diagnostics and LSP
    DiagnosticError = { fg = d.error },
    DiagnosticWarn = { fg = d.warning },
    DiagnosticInfo = { fg = d.info },
    DiagnosticHint = { fg = d.hint },
    DiagnosticOk = { fg = g.added },
    DiagnosticUnderlineError = { undercurl = true, sp = d.error },
    DiagnosticUnderlineWarn = { undercurl = true, sp = d.warning },
    DiagnosticUnderlineInfo = { undercurl = true, sp = d.info },
    DiagnosticUnderlineHint = { undercurl = true, sp = d.hint },
    DiagnosticUnderlineOk = { undercurl = true, sp = g.added },
    DiagnosticVirtualTextError = { fg = d.error, bg = tint(d.error, 0.1) },
    DiagnosticVirtualTextWarn = { fg = d.warning, bg = tint(d.warning, 0.1) },
    DiagnosticVirtualTextInfo = { fg = d.info, bg = tint(d.info, 0.1) },
    DiagnosticVirtualTextHint = { fg = d.hint, bg = tint(d.hint, 0.1) },
    DiagnosticUnnecessary = { fg = u.fg_dim },
    DiagnosticDeprecated = { strikethrough = true, sp = u.fg_dim },
    LspReferenceText = { bg = u.reference },
    LspReferenceRead = { link = "LspReferenceText" },
    LspReferenceWrite = { link = "LspReferenceText" },
    LspInlayHint = { fg = u.fg_dim, italic = true },
    LspCodeLens = { fg = u.fg_dim },
    LspSignatureActiveParameter = { bg = u.selection_inactive, bold = true },

    -- Legacy syntax
    Comment = role("comment"),
    Constant = role("constant"),
    String = role("string"),
    Character = role("string"),
    Number = role("number"),
    Float = role("number"),
    Boolean = role("keyword"),
    Identifier = role("variable"),
    Function = role("func"),
    Statement = role("keyword"),
    Conditional = role("keyword_control"),
    Repeat = role("keyword_control"),
    Label = role("keyword_control"),
    Exception = role("keyword_control"),
    Keyword = role("keyword"),
    Operator = role("operator"),
    PreProc = role("keyword_control"),
    Include = role("keyword_control"),
    Define = role("keyword"),
    Macro = role("func"),
    PreCondit = role("keyword_control"),
    Type = role("type"),
    StorageClass = role("keyword"),
    Structure = role("type"),
    Typedef = role("type"),
    Special = role("string_escape"),
    SpecialChar = role("string_escape"),
    Tag = role("tag"),
    Delimiter = role("punctuation"),
    SpecialComment = role("doc_tag"),
    Debug = { fg = d.warning },
    Underlined = { underline = true },
    Ignore = { fg = u.fg_dim },
    Error = { fg = d.error },
    Todo = { fg = s.todo, bold = true },

    -- Tree-sitter
    ["@variable"] = role("variable"),
    ["@variable.builtin"] = role("builtin"),
    ["@variable.parameter"] = role("parameter"),
    ["@variable.parameter.builtin"] = role("builtin"),
    ["@variable.member"] = role("property"),
    ["@property"] = role("property"),
    ["@constant"] = role("constant"),
    ["@constant.builtin"] = role("keyword"),
    ["@constant.macro"] = role("constant"),
    ["@module"] = role("module"),
    ["@module.builtin"] = role("module"),
    ["@label"] = role("keyword_control"),
    ["@string"] = role("string"),
    ["@string.documentation"] = role("comment"),
    ["@string.regexp"] = role("string_escape"),
    ["@string.escape"] = role("string_escape"),
    ["@string.special"] = role("string_escape"),
    ["@string.special.symbol"] = role("constant"),
    ["@string.special.url"] = role("link", { underline = true }),
    ["@string.special.path"] = role("string"),
    ["@character"] = role("string"),
    ["@character.special"] = role("string_escape"),
    ["@boolean"] = role("keyword"),
    ["@number"] = role("number"),
    ["@number.float"] = role("number"),
    ["@type"] = role("type"),
    ["@type.builtin"] = role("keyword"),
    ["@type.definition"] = role("type"),
    ["@attribute"] = role("annotation"),
    ["@attribute.builtin"] = role("annotation"),
    ["@function"] = role("func"),
    ["@function.builtin"] = role("func"),
    ["@function.call"] = role("func"),
    ["@function.macro"] = role("func"),
    ["@function.method"] = role("method"),
    ["@function.method.call"] = role("method"),
    ["@constructor"] = role("type"),
    ["@constructor.lua"] = role("punctuation"),
    ["@operator"] = role("operator"),
    ["@keyword"] = role("keyword"),
    ["@keyword.coroutine"] = role("keyword_control"),
    ["@keyword.import"] = role("keyword_control"),
    ["@keyword.repeat"] = role("keyword_control"),
    ["@keyword.return"] = role("keyword_control"),
    ["@keyword.exception"] = role("keyword_control"),
    ["@keyword.conditional"] = role("keyword_control"),
    ["@keyword.conditional.ternary"] = role("operator"),
    ["@keyword.directive"] = role("keyword_control"),
    ["@punctuation"] = role("punctuation"),
    ["@punctuation.special"] = role("string_escape"),
    ["@comment"] = role("comment"),
    ["@comment.documentation"] = role("comment"),
    ["@comment.error"] = { fg = d.error, bold = true },
    ["@comment.warning"] = { fg = d.warning, bold = true },
    ["@comment.todo"] = { fg = s.todo, bold = true },
    ["@comment.note"] = { fg = d.info, bold = true },
    ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.underline"] = { underline = true },
    ["@markup.heading"] = role("heading", { bold = true }),
    ["@markup.quote"] = role("comment", { italic = true }),
    ["@markup.math"] = role("constant"),
    ["@markup.link"] = role("link"),
    ["@markup.link.url"] = role("link", { underline = true }),
    ["@markup.raw"] = role("code"),
    ["@markup.list"] = role("keyword_control"),
    ["@markup.list.checked"] = { fg = g.added },
    ["@markup.list.unchecked"] = { fg = u.fg_dim },
    ["@diff.plus"] = { fg = g.added },
    ["@diff.minus"] = { fg = g.removed },
    ["@diff.delta"] = { fg = g.changed },
    ["@tag"] = role("tag"),
    ["@tag.builtin"] = role("tag"),
    ["@tag.attribute"] = role("tag_attribute"),
    ["@tag.delimiter"] = role("punctuation"),

    -- LSP semantic tokens that differ from the default links
    ["@lsp.type.interface"] = role("interface"),
    ["@lsp.type.enumMember"] = role("constant"),
    ["@lsp.mod.deprecated"] = { strikethrough = true },
  }
end

--- Terminal ANSI colors 0-15.
---@param p BlackModern.Palette Palette resolved with `M.resolve`.
---@return string[]
function M.terminal(p)
  local u, s, d, g = p.ui, p.syntax, p.diag, p.git
  local normal = { u.panel, d.error, g.added, d.warning, s.keyword, s.annotation, s.type, u.fg }
  local colors = vim.list_extend({}, normal)
  colors[9] = u.line_nr
  for i = 10, 16 do
    colors[i] = normal[i - 8]
  end
  return colors
end

return M
