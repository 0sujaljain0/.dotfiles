-- A plain 'statusline' expression rendered by Lua. Each section is a small
-- function returning a statusline string; reorder or add sections in M.render.
local M = {}

local modes = {
    n = { "NORMAL", "Normal" },
    no = { "PENDING", "Normal" },
    i = { "INSERT", "Insert" },
    ic = { "INSERT", "Insert" },
    v = { "VISUAL", "Visual" },
    V = { "V-LINE", "Visual" },
    ["\22"] = { "V-BLOCK", "Visual" },
    s = { "SELECT", "Visual" },
    S = { "S-LINE", "Visual" },
    ["\19"] = { "S-BLOCK", "Visual" },
    R = { "REPLACE", "Replace" },
    c = { "COMMAND", "Command" },
    t = { "TERMINAL", "Command" },
    nt = { "NORMAL", "Normal" },
}

local severities = {
    { vim.diagnostic.severity.ERROR, "E", "DiagnosticError" },
    { vim.diagnostic.severity.WARN, "W", "DiagnosticWarn" },
    { vim.diagnostic.severity.INFO, "I", "DiagnosticInfo" },
    { vim.diagnostic.severity.HINT, "H", "DiagnosticHint" },
}

local function hl(group, text)
    return ("%%#%s#%s%%*"):format(group, text)
end

local function esc(text)
    return (text:gsub("%%", "%%%%"))
end

function M.mode()
    local m = modes[vim.api.nvim_get_mode().mode] or modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or { "?", "Normal" }
    return hl("StlMode" .. m[2], " " .. m[1] .. " ")
end

function M.recording()
    local reg = vim.fn.reg_recording()
    return reg ~= "" and hl("StlModeReplace", " @" .. reg .. " ") or ""
end

function M.git()
    local head = vim.b.gitsigns_head
    if not head or head == "" then return "" end
    local out = hl("StlMuted", "\u{e725} " .. esc(head))
    local d = vim.b.gitsigns_status_dict or {}
    if (d.added or 0) > 0 then out = out .. hl("GitSignsAdd", " +" .. d.added) end
    if (d.changed or 0) > 0 then out = out .. hl("GitSignsChange", " ~" .. d.changed) end
    if (d.removed or 0) > 0 then out = out .. hl("GitSignsDelete", " -" .. d.removed) end
    return out
end

function M.file()
    local name = vim.fn.expand("%:~:.")
    if name == "" then name = "[No Name]" end
    local dir, base = name:match("^(.*/)(.*)$")
    local out = dir and hl("StlMuted", esc(dir)) .. hl("StlFile", esc(base)) or hl("StlFile", esc(name))
    if vim.bo.modified then out = out .. hl("StlModified", " ●") end
    if vim.bo.readonly or not vim.bo.modifiable then out = out .. hl("StlMuted", " \u{f023}") end
    return out
end

function M.diagnostics()
    local counts = vim.diagnostic.count(0)
    local parts = {}
    for _, s in ipairs(severities) do
        if counts[s[1]] then parts[#parts + 1] = hl(s[3], s[2] .. counts[s[1]]) end
    end
    return table.concat(parts, " ")
end

-- "[3/17]" while the cursor sits on a search match ('hlsearch' is off, so
-- this only shows right after n/N/*/#//).
function M.search()
    if vim.fn.getreg("/") == "" then return "" end
    local ok, sc = pcall(vim.fn.searchcount, { maxcount = 999, timeout = 50 })
    if not ok or sc.total == 0 or sc.exact_match ~= 1 then return "" end
    local total = sc.incomplete == 2 and ">" .. sc.maxcount or sc.total
    return hl("StlModeCommand", ("[%d/%s]"):format(sc.current, total))
end

function M.progress()
    return esc(vim.ui.progress_status() or "")
end

function M.lsp()
    local names = vim.tbl_map(function(c) return c.name end, vim.lsp.get_clients({ bufnr = 0 }))
    return #names > 0 and hl("StlMuted", "\u{f085} " .. table.concat(names, ",")) or ""
end

function M.filetype()
    return vim.bo.filetype ~= "" and hl("StlMuted", vim.bo.filetype) or ""
end

function M.position()
    return hl("StlFile", "%l:%c") .. hl("StlMuted", " %P ")
end

local function join(sections)
    return table.concat(vim.tbl_filter(function(s) return s ~= "" end, sections), "  ")
end

function M.render()
    return join({ M.mode(), M.recording(), M.git(), M.file() })
        .. "%="
        .. join({ M.search(), require("config.compile").status(), M.progress(), M.diagnostics(), M.lsp(), M.filetype(), M.position() })
end

-- Colors are derived from the active colorscheme, so they follow theme changes.
local function set_highlights()
    local function fg(name)
        return vim.api.nvim_get_hl(0, { name = name, link = false }).fg
    end
    local set = vim.api.nvim_set_hl
    set(0, "StlModeNormal", { fg = fg("Function"), bold = true })
    set(0, "StlModeInsert", { fg = fg("String"), bold = true })
    set(0, "StlModeVisual", { fg = fg("Statement"), bold = true })
    set(0, "StlModeReplace", { fg = fg("DiagnosticError"), bold = true })
    set(0, "StlModeCommand", { fg = fg("Constant"), bold = true })
    set(0, "StlFile", { fg = fg("Normal"), bold = true })
    set(0, "StlModified", { fg = fg("DiagnosticWarn") })
    set(0, "StlMuted", { link = "Comment" })
end

local group = vim.api.nvim_create_augroup("config.statusline", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach", "LspProgress", "DiagnosticChanged", "RecordingEnter", "RecordingLeave" }, {
    group = group,
    callback = vim.schedule_wrap(function() vim.cmd.redrawstatus() end),
})
vim.api.nvim_create_autocmd("User", {
    group = group,
    pattern = "GitSignsUpdate",
    callback = function() vim.cmd.redrawstatus() end,
})

set_highlights()
vim.o.statusline = "%{%v:lua.require'config.statusline'.render()%}"

return M
