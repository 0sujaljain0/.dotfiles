-- The gutter, left to right:  [diagnostic sign | fold arrow] [line number] [git bar]
-- Rendered through 'statuscolumn'; while it is evaluated, the window being
-- drawn is the current window.
local M = {}

local ns_names = {}
local function ns_name(id)
    if not ns_names[id] then
        for name, nid in pairs(vim.api.nvim_get_namespaces()) do ns_names[nid] = name end
    end
    return ns_names[id] or ""
end

-- Returns the git sign and the highest-priority other sign on a line.
local function signs(lnum)
    local git, other
    local marks = vim.api.nvim_buf_get_extmarks(0, -1, { lnum - 1, 0 }, { lnum - 1, -1 }, { details = true, type = "sign" })
    for _, m in ipairs(marks) do
        local d = m[4]
        if d.sign_text then
            if ns_name(d.ns_id):find("gitsigns") then
                git = d
            elseif not other or (d.priority or 0) > (other.priority or 0) then
                other = d
            end
        end
    end
    return git, other
end

local function hl(group, text)
    return group and ("%#" .. group .. "#" .. text .. "%*") or text
end

function M.render()
    if not (vim.wo.number or vim.wo.relativenumber) then return "" end -- terminals etc.
    if vim.v.virtnum ~= 0 then return "" end -- wrapped or virtual lines
    local lnum = vim.v.lnum
    local git, other = signs(lnum)

    local left
    if vim.fn.foldclosed(lnum) == lnum then
        left = hl("FoldColumn", "\u{f054} ")
    elseif other then
        left = hl(other.sign_hl_group, vim.trim(other.sign_text) .. " ")
    else
        left = "  "
    end

    local current = vim.v.relnum == 0
    local n = (vim.wo.relativenumber and not current) and vim.v.relnum or lnum
    local num = hl(current and "CursorLineNr" or "LineNr", "%=" .. n)

    local bar = git and hl(git.sign_hl_group, vim.trim(git.sign_text)) or " "
    return left .. num .. " " .. bar .. " "
end

vim.o.statuscolumn = "%{%v:lua.require'config.statuscolumn'.render()%}"

return M
