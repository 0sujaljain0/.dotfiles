-- Finding files and text with stock commands:
--   :find <fuzzy>   files from fd, fuzzy-matched, popup as you type
--   :grep <pattern> ripgrep into the quickfix list
local M = {}
local map = vim.keymap.set

-- :find --------------------------------------------------------------------

local files -- cached for one command line, so typing stays fast

function M.findfunc(arg, _)
    files = files or vim.fn.systemlist({ "fd", "--type", "f", "--hidden", "--follow", "--exclude", ".git", "--exclude", "node_modules" })
    if arg == "" then return files end
    return vim.fn.matchfuzzy(files, arg, { limit = 200 })
end

vim.o.findfunc = "v:lua.require'config.find'.findfunc"

vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = vim.api.nvim_create_augroup("config.find", { clear = true }),
    callback = function() files = nil end,
})

-- :grep / :Grep ------------------------------------------------------------
--
-- :Grep {pattern} is a live grep: matches show in the completion popup as you
-- type. <CR> on a highlighted match jumps there; <CR> with nothing highlighted
-- puts every match in the quickfix list. The pattern is a ripgrep regex, taken
-- literally when it isn't a valid one (so "foo(" works). Plain :grep is still
-- there for rg flags (:grep -t go "func \w+").

vim.o.grepprg = "rg --vimgrep --smart-case --hidden --glob=!.git"
vim.o.grepformat = "%f:%l:%c:%m"

local rg = { "rg", "--vimgrep", "--smart-case", "--hidden", "--glob=!.git", "--max-columns=200", "--max-columns-preview" }

--- ripgrep output lines (file:line:col:text) for args; nil if rg rejected them.
local function rg_lines(args, timeout)
    local out = vim.system(vim.list_extend(vim.deepcopy(rg), args), { text = true }):wait(timeout)
    if out.code == 2 and (out.stderr or ""):find("regex parse error", 1, true) then return nil end
    return vim.split(out.stdout or "", "\n", { trimempty = true })
end

--- Search for a pattern: as a regex, or literally if it isn't a valid one.
local function search(pattern, timeout)
    return rg_lines({ "--", pattern }, timeout) or rg_lines({ "--fixed-strings", "--", pattern }, timeout) or {}
end

--- Put ripgrep output lines in the quickfix list and open it.
local function to_quickfix(lines, title)
    vim.fn.setqflist({}, " ", { title = title, lines = lines, efm = vim.o.grepformat })
    if #lines == 0 then
        vim.notify("No matches", vim.log.levels.INFO)
    else
        vim.cmd("botright copen")
    end
end

--- Run ripgrep with literal arguments (no cmdline escaping) and open the results.
function M.grep(args, title)
    to_quickfix(rg_lines(args) or {}, title or table.concat(args, " "))
end

-- Popup entries look like "path:12:5: the matching line". Picking one replaces
-- only the last typed word, so look for it anywhere in the command line.
local entry_pattern = "(%S+):(%d+):(%d+): "

function M.grep_complete(_, cmdline)
    local pattern = cmdline:match("^%s*Grep!?%s+(.*)$")
    if not pattern or #pattern < 2 or pattern:match(entry_pattern) then return {} end
    local items = {}
    for _, line in ipairs(search(pattern, 500)) do
        local file, lnum, col, text = line:match("^(.-):(%d+):(%d+):(.*)$")
        if file then items[#items + 1] = ("%s:%s:%s: %s"):format(file, lnum, col, vim.trim(text)) end
        if #items == 100 then break end
    end
    return items
end

vim.api.nvim_create_user_command("Grep", function(o)
    local file, lnum, col = o.args:match(entry_pattern)
    if file and vim.fn.filereadable(file) == 1 then
        vim.cmd.edit(vim.fn.fnameescape(file))
        vim.api.nvim_win_set_cursor(0, { tonumber(lnum), tonumber(col) - 1 })
        vim.cmd("normal! zvzz")
        return
    end
    to_quickfix(search(o.args), "Grep: " .. o.args)
end, { nargs = "+", complete = "customlist,v:lua.require'config.find'.grep_complete", desc = "Live grep" })

-- Keymaps ------------------------------------------------------------------

map("n", "<leader>pf", ":find ", { desc = "Find file" })
map("n", "<C-p>", ":find ", { desc = "Find file" })
map("n", "<leader>pb", ":buffer ", { desc = "Switch buffer" })
map("n", "<leader>sh", ":help ", { desc = "Search help" })
map("n", "<leader>ps", ":Grep ", { desc = "Live grep" })
map("n", "<leader>sw", function()
    local word = vim.fn.expand("<cword>")
    M.grep({ "--word-regexp", "--fixed-strings", "--", word }, "Grep: " .. word)
end, { desc = "Grep word under cursor" })

return M
