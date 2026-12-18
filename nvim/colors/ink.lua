-- ink: a sober, high-contrast dark theme. Every syntax role gets its own
-- clear hue, and all hues sit in one lightness band (10.8–13:1 on #101010),
-- so the code is vivid and easy to read without any one color shouting. Text is a
-- warm off-white; syntax noise steps down through warm grays.
--
--   vim.g.ink_transparent = false  -- before :colorscheme ink, for a solid background

vim.cmd.highlight("clear")
vim.g.colors_name = "ink"
vim.o.background = "dark"

local p = {
    -- Backgrounds
    bg = "#101010", -- matches Ghostty's background
    bg_float = "#171716",
    bg_line = "#1e1d1b",
    bg_select = "#35322d",
    bg_search = "#4a3f2a",
    bg_ref = "#2c3747", -- other uses of the symbol under the cursor: cool, unlike Visual/Search

    -- Neutrals (warm). Contrast on #101010: fg 16.4, soft ~13, mid 7.7, dim 4.9
    white = "#ffffff",
    fg = "#f2eee6",
    soft = "#ddd8cf",
    mid = "#aba49a",
    dim = "#878076",
    faint = "#524d46",
    ghost = "#2e2c29",

    -- Syntax hues: one lightness band (10.8–13:1), clear but not neon
    lavender = "#d0bfff", -- keywords
    blue = "#90cdff", -- functions
    teal = "#6fdcc4", -- types
    sage = "#b4e394", -- strings
    apricot = "#ffc07f", -- constants, numbers
    rose = "#ffadbb", -- escapes, builtins, special

    -- Signals
    red = "#ff8077",
    yellow = "#ffd27a",
    green = "#97e07f",

    -- Diff backgrounds
    diff_add = "#1a261b",
    diff_delete = "#2c1a19",
    diff_change = "#1b2230",
    diff_text = "#2a3850",
}

local bg = vim.g.ink_transparent == false and p.bg or "NONE"

local groups = {
    -- Editor --------------------------------------------------------------
    Normal = { fg = p.fg, bg = bg },
    NormalNC = { link = "Normal" },
    -- Floats share the editor background; the thin border alone separates them.
    NormalFloat = { fg = p.fg, bg = bg },
    FloatBorder = { fg = p.faint, bg = bg },
    FloatTitle = { fg = p.lavender, bg = bg, bold = true },
    FloatFooter = { fg = p.dim, bg = bg },
    Cursor = { fg = p.bg, bg = p.fg },
    TermCursor = { link = "Cursor" },
    CursorLine = { bg = p.bg_line },
    CursorColumn = { link = "CursorLine" },
    ColorColumn = { bg = p.bg_line },
    LineNr = { fg = p.faint },
    LineNrAbove = { link = "LineNr" },
    LineNrBelow = { link = "LineNr" },
    CursorLineNr = { fg = p.apricot, bold = true },
    SignColumn = { bg = bg },
    FoldColumn = { fg = p.faint, bg = bg },
    Folded = { fg = p.mid, bg = p.bg_line },
    VertSplit = { fg = p.ghost },
    WinSeparator = { fg = p.ghost },
    EndOfBuffer = { fg = p.ghost },
    NonText = { fg = p.ghost },
    Whitespace = { fg = p.ghost },
    SpecialKey = { fg = p.faint },
    Conceal = { fg = p.dim },

    Visual = { bg = p.bg_select },
    VisualNOS = { link = "Visual" },
    Search = { fg = p.white, bg = p.bg_search },
    IncSearch = { fg = p.bg, bg = p.apricot, bold = true },
    CurSearch = { link = "IncSearch" },
    Substitute = { fg = p.bg, bg = p.rose },
    MatchParen = { fg = p.apricot, bold = true, underline = true },

    Pmenu = { fg = p.soft, bg = bg },
    PmenuSel = { fg = p.white, bg = p.bg_select, bold = true },
    PmenuSbar = { bg = bg },
    PmenuThumb = { bg = p.faint },
    PmenuMatch = { fg = p.blue, bold = true },
    PmenuMatchSel = { fg = p.blue, bg = p.bg_select, bold = true },
    PmenuKind = { fg = p.teal, bg = bg },
    PmenuExtra = { fg = p.dim, bg = bg },
    PmenuBorder = { link = "FloatBorder" },
    WildMenu = { link = "PmenuSel" },

    StatusLine = { fg = p.soft, bg = bg },
    StatusLineNC = { fg = p.dim, bg = bg },
    TabLine = { fg = p.dim, bg = bg },
    TabLineFill = { bg = bg },
    TabLineSel = { fg = p.white, bg = bg, bold = true },
    WinBar = { fg = p.soft, bg = bg, bold = true },
    WinBarNC = { fg = p.dim, bg = bg },

    Title = { fg = p.lavender, bold = true },
    Directory = { fg = p.blue, bold = true },
    Question = { fg = p.teal },
    MoreMsg = { fg = p.teal, bold = true },
    ModeMsg = { fg = p.soft },
    MsgArea = { fg = p.soft },
    ErrorMsg = { fg = p.red, bold = true },
    WarningMsg = { fg = p.yellow },
    QuickFixLine = { bg = p.bg_select, bold = true },
    qfFileName = { fg = p.blue },
    qfLineNr = { fg = p.dim },

    -- Compilation mode (lua/config/compile.lua)
    CompileTitle = { fg = p.lavender, bold = true },
    CompileCommand = { fg = p.white, bold = true },
    CompileDim = { fg = p.dim },
    CompileRunning = { fg = p.apricot, bold = true },
    CompileOk = { fg = p.green, bold = true },
    CompileFail = { fg = p.red, bold = true },
    CompileWarn = { fg = p.yellow, bold = true },
    CompileLocation = { fg = p.blue, underline = true },

    SpellBad = { undercurl = true, sp = p.red },
    SpellCap = { undercurl = true, sp = p.yellow },
    SpellLocal = { undercurl = true, sp = p.teal },
    SpellRare = { undercurl = true, sp = p.lavender },

    -- Syntax ----------------------------------------------------------------
    Comment = { fg = p.dim, italic = true },

    -- Bold marks structure: keywords, definitions, literal true/false/nil.
    Keyword = { fg = p.lavender, bold = true },
    Statement = { fg = p.lavender, bold = true },
    Conditional = { link = "Statement" },
    Repeat = { link = "Statement" },
    Label = { link = "Statement" },
    Exception = { link = "Statement" },
    StorageClass = { fg = p.lavender, bold = true },
    Structure = { fg = p.lavender, bold = true },
    Typedef = { fg = p.lavender, bold = true },
    PreProc = { fg = p.lavender },
    Include = { fg = p.lavender, bold = true },
    Define = { link = "PreProc" },
    Macro = { fg = p.rose },

    Function = { fg = p.blue },
    Type = { fg = p.teal },
    Identifier = { fg = p.fg },
    Operator = { fg = p.mid },
    Delimiter = { fg = p.mid },
    Special = { fg = p.rose },
    SpecialChar = { fg = p.rose },
    Tag = { fg = p.blue },
    Underlined = { underline = true },
    Todo = { fg = p.bg, bg = p.apricot, bold = true },
    Error = { fg = p.red },

    String = { fg = p.sage },
    Character = { fg = p.sage },
    Constant = { fg = p.apricot },
    Number = { fg = p.apricot },
    Float = { fg = p.apricot },
    Boolean = { fg = p.apricot, bold = true },

    -- Treesitter ------------------------------------------------------------
    ["@variable"] = { fg = p.fg },
    ["@variable.builtin"] = { fg = p.rose, italic = true },
    ["@variable.parameter"] = { fg = p.soft, italic = true },
    ["@variable.member"] = { fg = p.soft },
    ["@property"] = { fg = p.soft },
    ["@constant.builtin"] = { fg = p.apricot, bold = true },
    ["@module"] = { fg = p.soft },
    ["@label"] = { fg = p.lavender },
    ["@string.escape"] = { fg = p.rose },
    ["@string.special"] = { fg = p.rose },
    ["@string.regexp"] = { fg = p.rose },
    ["@string.special.url"] = { fg = p.sage, underline = true },
    ["@function"] = { fg = p.blue, bold = true }, -- definitions
    ["@function.method"] = { fg = p.blue, bold = true },
    ["@function.builtin"] = { fg = p.rose },
    ["@function.call"] = { fg = p.blue }, -- calls stay regular weight
    ["@function.method.call"] = { fg = p.blue },
    ["@constructor"] = { fg = p.teal },
    ["@type.definition"] = { fg = p.teal, bold = true },
    ["@type.builtin"] = { fg = p.teal, italic = true },
    ["@keyword"] = { fg = p.lavender, bold = true },
    ["@keyword.return"] = { fg = p.lavender, bold = true, italic = true },
    ["@keyword.function"] = { fg = p.lavender, bold = true },
    ["@keyword.operator"] = { fg = p.lavender, bold = true },
    ["@keyword.import"] = { fg = p.lavender, bold = true },
    ["@punctuation"] = { fg = p.mid },
    ["@punctuation.bracket"] = { fg = p.mid },
    ["@punctuation.delimiter"] = { fg = p.dim },
    ["@punctuation.special"] = { fg = p.rose },
    ["@tag"] = { fg = p.blue },
    ["@tag.attribute"] = { fg = p.teal, italic = true },
    ["@tag.delimiter"] = { fg = p.dim },
    ["@comment.todo"] = { link = "Todo" },
    ["@comment.error"] = { fg = p.bg, bg = p.red, bold = true },
    ["@comment.warning"] = { fg = p.bg, bg = p.yellow, bold = true },
    ["@comment.note"] = { fg = p.bg, bg = p.blue, bold = true },

    -- Markup (markdown, help)
    ["@markup.heading"] = { fg = p.lavender, bold = true },
    ["@markup.heading.1"] = { fg = p.apricot, bold = true },
    ["@markup.heading.2"] = { fg = p.lavender, bold = true },
    ["@markup.heading.3"] = { fg = p.blue, bold = true },
    ["@markup.strong"] = { fg = p.white, bold = true },
    ["@markup.italic"] = { italic = true },
    ["@markup.strikethrough"] = { strikethrough = true },
    ["@markup.underline"] = { underline = true },
    ["@markup.quote"] = { fg = p.mid, italic = true },
    ["@markup.raw"] = { fg = p.sage },
    ["@markup.link"] = { fg = p.blue },
    ["@markup.link.label"] = { fg = p.blue },
    ["@markup.link.url"] = { fg = p.dim, underline = true },
    ["@markup.list"] = { fg = p.rose },
    ["@markup.list.checked"] = { fg = p.green },
    ["@markup.list.unchecked"] = { fg = p.dim },

    -- LSP -------------------------------------------------------------------
    ["@lsp.type.namespace"] = { link = "@module" },
    ["@lsp.type.parameter"] = { link = "@variable.parameter" },
    ["@lsp.type.property"] = { link = "@property" },
    ["@lsp.typemod.variable.defaultLibrary"] = { link = "@variable.builtin" },
    ["@lsp.typemod.function.defaultLibrary"] = { link = "@function.builtin" },
    -- LSP tags calls and definitions alike; only definitions get bold.
    ["@lsp.type.function"] = { fg = p.blue },
    ["@lsp.type.method"] = { fg = p.blue },
    ["@lsp.typemod.function.definition"] = { fg = p.blue, bold = true },
    ["@lsp.typemod.method.definition"] = { fg = p.blue, bold = true },
    ["@lsp.typemod.function.declaration"] = { fg = p.blue, bold = true },
    ["@lsp.typemod.method.declaration"] = { fg = p.blue, bold = true },
    LspReferenceText = { bg = p.bg_ref, bold = true },
    LspReferenceRead = { bg = p.bg_ref, bold = true },
    LspReferenceWrite = { bg = p.bg_ref, bold = true, underline = true, sp = p.apricot }, -- assignments
    LspInlayHint = { fg = p.faint, italic = true },
    LspCodeLens = { fg = p.faint },
    LspSignatureActiveParameter = { fg = p.apricot, bold = true, underline = true },

    -- Diagnostics -----------------------------------------------------------
    DiagnosticError = { fg = p.red },
    DiagnosticWarn = { fg = p.yellow },
    DiagnosticInfo = { fg = p.blue },
    DiagnosticHint = { fg = p.teal },
    DiagnosticOk = { fg = p.green },
    DiagnosticVirtualTextError = { fg = p.red, italic = true },
    DiagnosticVirtualTextWarn = { fg = p.yellow, italic = true },
    DiagnosticVirtualTextInfo = { fg = p.blue, italic = true },
    DiagnosticVirtualTextHint = { fg = p.teal, italic = true },
    DiagnosticVirtualLinesError = { fg = p.red, italic = true },
    DiagnosticVirtualLinesWarn = { fg = p.yellow, italic = true },
    DiagnosticVirtualLinesInfo = { fg = p.blue, italic = true },
    DiagnosticVirtualLinesHint = { fg = p.teal, italic = true },
    DiagnosticUnderlineError ={ undercurl = true, sp = p.red },
    DiagnosticUnderlineWarn = { undercurl = true, sp = p.yellow },
    DiagnosticUnderlineInfo = { undercurl = true, sp = p.blue },
    DiagnosticUnderlineHint = { undercurl = true, sp = p.teal },
    DiagnosticUnnecessary = { fg = p.dim },
    DiagnosticDeprecated = { strikethrough = true, sp = p.dim },

    -- Diff and git ----------------------------------------------------------
    DiffAdd = { bg = p.diff_add },
    DiffDelete = { fg = p.faint, bg = p.diff_delete },
    DiffChange = { bg = p.diff_change },
    DiffText = { bg = p.diff_text, bold = true },
    Added = { fg = p.green },
    Removed = { fg = p.red },
    Changed = { fg = p.blue },
    diffAdded = { link = "Added" },
    diffRemoved = { link = "Removed" },
    diffChanged = { link = "Changed" },
    diffFile = { fg = p.lavender, bold = true },
    diffLine = { fg = p.dim },
    GitSignsAdd = { fg = p.green },
    GitSignsChange = { fg = p.blue },
    GitSignsDelete = { fg = p.red },
    GitSignsCurrentLineBlame = { fg = p.faint, italic = true },
    fugitiveHeader = { fg = p.lavender, bold = true },
    fugitiveSymbolicRef = { fg = p.apricot },
    fugitiveHash = { fg = p.dim },
    fugitiveUntrackedHeading = { fg = p.mid, bold = true },
    fugitiveUnstagedHeading = { fg = p.yellow, bold = true },
    fugitiveStagedHeading = { fg = p.green, bold = true },

    -- Plugins ---------------------------------------------------------------
    TreesitterContext = { bg = p.bg_float },
    TreesitterContextLineNumber = { fg = p.dim, bg = p.bg_float },
    TreesitterContextBottom = { underline = true, sp = p.ghost },
    OilDir = { fg = p.blue, bold = true },
    OilDirIcon = { fg = p.blue },
    OilFile = { fg = p.fg },
    OilSize = { fg = p.dim },
    OilCreate = { fg = p.green },
    OilDelete = { fg = p.red },
    OilMove = { fg = p.yellow },
    OilCopy = { fg = p.teal },
    OutlineCurrent = { fg = p.apricot, bold = true },
    OutlineGuides = { fg = p.ghost },
    OutlineDetails = { fg = p.dim },
    OutlineLineno = { fg = p.faint },
    MiniIconsAzure = { fg = p.blue },
    MiniIconsBlue = { fg = p.blue },
    MiniIconsCyan = { fg = p.teal },
    MiniIconsGreen = { fg = p.sage },
    MiniIconsGrey = { fg = p.mid },
    MiniIconsOrange = { fg = p.apricot },
    MiniIconsPurple = { fg = p.lavender },
    MiniIconsRed = { fg = p.rose },
    MiniIconsYellow = { fg = p.yellow },
}

for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
end

-- Terminal buffers use the same 16 colours as ghostty/themes/ink.
local term = {
    "#1e1d1b", p.red, p.green, p.yellow, p.blue, p.lavender, p.teal, p.soft,
    p.dim, "#ffa49c", p.sage, p.apricot, "#b8dcff", p.rose, "#9ae8d6", p.white,
}
for i, color in ipairs(term) do
    vim.g["terminal_color_" .. (i - 1)] = color
end
