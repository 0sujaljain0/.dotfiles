-- Compilation mode, after Emacs's M-x compile, on the stock API.
--
--   :Compile [cmd]  run cmd in the background (prompted, pre-filled with this
--                   project's last command); output streams into a bottom split
--                   and every error it can parse lands in the quickfix list live
--   :Recompile      run the last command again
--   :CompileStop    kill it
--   :CompileToggle  show/hide the output window
--   :CompileZoom    output window full screen / back to normal
--
-- In the output: <CR> open the error under the cursor, ]e / [e next/previous error,
-- r recompile, <C-c> stop, + zoom, q close. Errors are parsed with the 'errorformat' of the
-- buffer you compiled from, so `:compiler go` (or cargo, tsc, ...) applies.
local M = {}

local ns = vim.api.nvim_create_namespace("config.compile")
local spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
local icon = "\u{f0ad}" -- wrench
local history_file = vim.fn.stdpath("state") .. "/compile.json"

-- Tried before 'errorformat': Terraform's "on main.tf line 12, in resource ...".
local extra_efm = { "on %f line %l%.%#" }

-- Highlights for well-known output lines: { pattern, group, whole line? }.
local keywords = {
    { "^%s*%-%-%- FAIL", "CompileFail" },
    { "^FAIL", "CompileFail" },
    { "^panic:", "CompileFail" },
    { "^make[^:]*: %*%*%*.*", "CompileFail" },
    { "^%s*%-%-%- PASS", "CompileOk" },
    { "^PASS", "CompileOk" },
    { "^ok ", "CompileOk" },
    { "^=== .*", "CompileDim", true },
    { "^make[^:]*: Entering directory.*", "CompileDim", true },
    { "^make[^:]*: Leaving directory.*", "CompileDim", true },
    { "^# .*", "CompileTitle", true }, -- go build: "# package"
}

local state = {
    buf = nil, -- output buffer, reused across runs
    job = nil, -- vim.SystemObj while running
    gen = 0, -- bumped per run; output from an older run is dropped
    cmd = nil,
    cwd = nil,
    efm = nil,
    status = "idle", -- running | ok | fail | stopped
    code = nil,
    start = 0,
    elapsed = 0,
    nlines = 0,
    partial = { stdout = "", stderr = "" },
    qf_id = nil,
    qf_count = 0,
    errors = 0,
    warnings = 0,
    error_at = {}, -- output line (1-based) -> quickfix index
    timer = nil,
    frame = 1,
}

-- Helpers -------------------------------------------------------------------

local function hl(group, text) return ("%%#%s#%s%%*"):format(group, text) end
local function esc(text) return (text:gsub("%%", "%%%%")) end

local function duration(s)
    if s < 60 then return ("%.1fs"):format(s) end
    return ("%dm%02ds"):format(math.floor(s / 60), math.floor(s % 60))
end

local function elapsed()
    return state.status == "running" and (vim.uv.hrtime() - state.start) / 1e9 or state.elapsed
end

local function plural(n, word) return ("%d %s%s"):format(n, word, n == 1 and "" or "s") end

-- Last command per project, kept across restarts.
local function history()
    local f = io.open(history_file)
    if not f then return {} end
    local ok, data = pcall(vim.json.decode, f:read("*a"))
    f:close()
    return ok and type(data) == "table" and data or {}
end

local function remember(cwd, cmd)
    local h = history()
    h[cwd] = cmd
    local f = io.open(history_file, "w")
    if f then
        f:write(vim.json.encode(h))
        f:close()
    end
end

local function guess(cwd)
    local function has(name) return vim.uv.fs_stat(cwd .. "/" .. name) ~= nil end
    if has("Makefile") or has("makefile") then return "make " end
    if has("go.mod") then return "go build ./... " end
    if has("Cargo.toml") then return "cargo build " end
    if has("package.json") then return "npm run build " end
    return "make "
end

-- Strip colors and carriage-return progress redraws.
local function clean(line)
    line = line:gsub("\27%[[%d;?]*[ -/]*[@-~]", ""):gsub("\27%][^\7]*\7", ""):gsub("\r+$", "")
    return line:match("[^\r]*$") -- what's left after the last redraw
end

-- Window and buffer -----------------------------------------------------------

local function find_win()
    if not state.buf then return end
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
        if vim.api.nvim_win_get_buf(win) == state.buf then return win end
    end
end

local function default_height() return math.max(10, math.floor(vim.o.lines * 0.3)) end

local function open_win()
    local win = find_win()
    if win then return win end
    win = vim.api.nvim_open_win(state.buf, false, {
        split = "below",
        win = -1, -- full width, at the bottom
        height = default_height(),
    })
    local opts = {
        number = false, relativenumber = false, statuscolumn = "", signcolumn = "yes:1",
        foldcolumn = "0", foldenable = false, list = false, spell = false,
        wrap = true, linebreak = true, breakindent = true,
        cursorline = true, cursorlineopt = "line", winfixheight = true,
        winbar = "%{%v:lua.require'config.compile'.winbar()%}",
    }
    for name, value in pairs(opts) do
        vim.api.nvim_set_option_value(name, value, { scope = "local", win = win })
    end
    return win
end

-- Follow new output, unless you're in the window reading something further up.
local function follow(prev_last)
    local win = find_win()
    if not win then return end
    if win == vim.api.nvim_get_current_win() and vim.api.nvim_win_get_cursor(win)[1] < prev_last then return end
    vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(state.buf), 0 })
end

local function redraw()
    if vim.fn.mode() == "c" then return end -- don't disturb a command line being typed
    vim.cmd.redrawstatus({ bang = true })
end

-- Parsing ---------------------------------------------------------------------

local function parse(text)
    local line = vim.trim(text)
    if line == "" then return end
    local item = vim.fn.getqflist({ lines = { line }, efm = state.efm }).items[1]
    if not item or item.valid ~= 1 or item.bufnr == 0 or item.lnum == 0 then return end
    if vim.fn.filereadable(vim.api.nvim_buf_get_name(item.bufnr)) == 0 then return end
    local t = (item.type or ""):lower()
    local warn = t == "w" or (t == "" and line:match("^[^%s]*:%d+[:%d]*%s*[Ww]arning") ~= nil)
    item.type = warn and "W" or "E"
    item.text = vim.trim(item.text)
    return item
end

-- Add one output line's decorations; returns its quickfix item, if any.
local function decorate(row, text)
    local set = vim.api.nvim_buf_set_extmark
    for _, k in ipairs(keywords) do
        local s, e = text:find(k[1])
        if s then
            if k[3] then s, e = 1, #text end
            set(state.buf, ns, row, s - 1, { end_col = e, hl_group = k[2] })
            break
        end
    end

    local item = parse(text)
    if not item then return end
    local warn = item.type == "W"
    set(state.buf, ns, row, 0, { sign_text = "▎", sign_hl_group = warn and "CompileWarn" or "CompileFail" })
    local s, e = text:find("[^%s:]+:%d+[:%d]*")
    if not s then s, e = text:find("%S+ line %d+") end
    if s then set(state.buf, ns, row, s - 1, { end_col = e, hl_group = "CompileLocation" }) end
    local ws, we = text:find(warn and "[Ww]arning:?" or "[Ee]rror:?")
    if ws then set(state.buf, ns, row, ws - 1, { end_col = we, hl_group = warn and "CompileWarn" or "CompileFail" }) end
    return item
end

local function append(lines, plain)
    if #lines == 0 then return end
    local buf = state.buf
    local prev_last = vim.api.nvim_buf_line_count(buf)
    vim.bo[buf].modifiable = true
    if state.nlines == 0 then
        vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    else
        vim.api.nvim_buf_set_lines(buf, -1, -1, false, lines)
    end
    vim.bo[buf].modifiable = false

    local items = {}
    for i, text in ipairs(lines) do
        local row = state.nlines + i - 1
        local item = not plain and decorate(row, text)
        if item then
            items[#items + 1] = item
            state.qf_count = state.qf_count + 1
            state.error_at[row + 1] = state.qf_count
            if item.type == "W" then state.warnings = state.warnings + 1 else state.errors = state.errors + 1 end
        end
    end
    state.nlines = state.nlines + #lines
    if #items > 0 then vim.fn.setqflist({}, "a", { id = state.qf_id, items = items }) end
    follow(prev_last)
end

local function get_buf()
    if state.buf and vim.api.nvim_buf_is_valid(state.buf) then return state.buf end
    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_name(buf, "compile://output")
    vim.bo[buf].filetype = "compile"
    vim.bo[buf].modifiable = false
    local function bmap(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = buf, nowait = true, desc = "Compile: " .. desc })
    end
    bmap("<CR>", function() M.open_error() end, "open error under cursor")
    bmap("]e", function() M.next_error_line(1) end, "next error")
    bmap("[e", function() M.next_error_line(-1) end, "previous error")
    bmap("r", function() M.recompile() end, "recompile")
    bmap("<C-c>", function() M.stop() end, "stop")
    bmap("q", "<cmd>close<CR>", "close")
    bmap("+", function() M.zoom() end, "zoom (full screen / normal)")
    state.buf = buf
    return buf
end

-- Running -----------------------------------------------------------------------

local function stop_timer()
    if state.timer then
        state.timer:stop()
        state.timer:close()
        state.timer = nil
    end
end

local function finish(code)
    stop_timer()
    for _, stream in ipairs({ "stdout", "stderr" }) do
        if state.partial[stream] ~= "" then append({ clean(state.partial[stream]) }) end
        state.partial[stream] = ""
    end
    state.job = nil
    state.code = code
    state.elapsed = (vim.uv.hrtime() - state.start) / 1e9
    if state.status == "running" then state.status = code == 0 and "ok" or "fail" end

    local word = ({ ok = "finished", fail = "exited " .. code, stopped = "stopped" })[state.status]
    local footer = ("%s · %s · %s"):format(word, duration(state.elapsed), os.date("%H:%M:%S"))
    append({ "", footer }, true)
    local row = state.nlines - 1
    local group = ({ ok = "CompileOk", fail = "CompileFail", stopped = "CompileWarn" })[state.status]
    vim.api.nvim_buf_set_extmark(state.buf, ns, row, 0, { end_col = #word, hl_group = group })
    vim.api.nvim_buf_set_extmark(state.buf, ns, row, #word, { end_col = #footer, hl_group = "CompileDim" })

    if not find_win() then
        local level = state.status == "ok" and vim.log.levels.INFO or vim.log.levels.WARN
        vim.notify(("%s: %s"):format(state.cmd, word), level)
    end
    redraw()
end

function M.run(cmd)
    cmd = vim.trim(cmd or "")
    if cmd == "" then return end
    if state.job then M.stop() end

    -- Compiling from the output buffer itself keeps the previous run's errorformat.
    if vim.api.nvim_get_current_buf() ~= state.buf or not state.efm then
        state.efm = table.concat(extra_efm, ",") .. "," .. vim.o.errorformat
    end
    state.cmd, state.cwd = cmd, vim.fn.getcwd()
    remember(state.cwd, cmd)

    state.gen = state.gen + 1
    local gen = state.gen
    local buf = get_buf()
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
    vim.bo[buf].modifiable = false
    state.nlines, state.qf_count, state.errors, state.warnings = 0, 0, 0, 0
    state.error_at, state.partial = {}, { stdout = "", stderr = "" }
    state.status, state.code, state.start = "running", nil, vim.uv.hrtime()

    vim.fn.setqflist({}, " ", { title = "Compile: " .. cmd })
    state.qf_id = vim.fn.getqflist({ id = 0 }).id
    open_win()

    local function reader(stream)
        return function(_, data)
            if not data then return end
            vim.schedule(function()
                if gen ~= state.gen then return end
                local lines = vim.split(state.partial[stream] .. data, "\n", { plain = true })
                state.partial[stream] = table.remove(lines)
                append(vim.tbl_map(clean, lines))
            end)
        end
    end

    local ok, job = pcall(vim.system, { vim.o.shell, vim.o.shellcmdflag, cmd }, {
        cwd = state.cwd,
        text = true,
        detach = true, -- own process group, so stop() takes the whole tree down
        env = { NO_COLOR = "1" },
        stdout = reader("stdout"),
        stderr = reader("stderr"),
    }, function(obj)
        vim.schedule(function()
            if gen == state.gen then finish(obj.code) end
        end)
    end)
    if not ok then
        state.status = "fail"
        append({ tostring(job) }, true)
        return
    end
    state.job = job

    state.frame = 1
    state.timer = vim.uv.new_timer()
    state.timer:start(100, 100, vim.schedule_wrap(function()
        state.frame = state.frame % #spinner + 1
        redraw()
    end))
    redraw()
end

function M.stop()
    if not state.job then return end
    state.status = "stopped"
    local pid = state.job.pid
    if not pcall(vim.uv.kill, -pid, "sigterm") then pcall(state.job.kill, state.job, "sigterm") end
end

function M.prompt()
    local cwd = vim.fn.getcwd()
    vim.ui.input({
        prompt = "Compile: ",
        default = history()[cwd] or guess(cwd),
        completion = "shellcmdline", -- command names first, then file paths
    }, function(cmd)
        if cmd then M.run(cmd) end
    end)
end

function M.recompile()
    local cmd = state.cmd and state.cwd == vim.fn.getcwd() and state.cmd or history()[vim.fn.getcwd()]
    if cmd then M.run(cmd) else M.prompt() end
end

function M.toggle()
    local win = find_win()
    if win then
        pcall(vim.api.nvim_win_close, win, false)
    elseif state.buf and vim.api.nvim_buf_is_valid(state.buf) then
        open_win()
    else
        vim.notify("Nothing compiled yet", vim.log.levels.INFO)
    end
end

-- Grow the output window to the full screen, or back to its normal height.
function M.zoom()
    local win = find_win()
    if not win then
        if not (state.buf and vim.api.nvim_buf_is_valid(state.buf)) then
            return vim.notify("Nothing compiled yet", vim.log.levels.INFO)
        end
        win = open_win()
        vim.w[win].compile_zoomed = false
    end
    if vim.w[win].compile_zoomed then
        vim.api.nvim_win_set_height(win, default_height())
        vim.w[win].compile_zoomed = false
    else
        vim.api.nvim_win_call(win, function() vim.cmd("resize") end) -- no count: as tall as possible
        vim.w[win].compile_zoomed = true
    end
end

-- Navigating errors -------------------------------------------------------------

function M.next_error_line(dir)
    local win = vim.api.nvim_get_current_win()
    local row = vim.api.nvim_win_get_cursor(win)[1] + dir
    while row >= 1 and row <= state.nlines do
        if state.error_at[row] then return vim.api.nvim_win_set_cursor(win, { row, 0 }) end
        row = row + dir
    end
end

-- Open the error under the cursor in the window you came from, and make it the
-- current quickfix entry so <M-J>/<M-K> carry on from there.
function M.open_error()
    local idx = state.error_at[vim.api.nvim_win_get_cursor(0)[1]]
    if not idx then return end
    local list = vim.fn.getqflist({ id = state.qf_id, idx = idx, items = 0, nr = 0 })
    local item = list.items and list.items[1]
    if not item then return end

    local here = vim.api.nvim_get_current_win()
    local target = vim.fn.win_getid(vim.fn.winnr("#"))
    if target == 0 or target == here or vim.api.nvim_win_get_config(target).relative ~= "" then
        target = nil
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            if win ~= here and vim.api.nvim_win_get_config(win).relative == "" then
                target = win
                break
            end
        end
    end
    if not target then target = vim.api.nvim_open_win(0, false, { split = "above", win = here }) end

    -- Make this run's list the current one, then select the entry in it.
    local delta = list.nr - vim.fn.getqflist({ nr = 0 }).nr
    if delta > 0 then vim.cmd("silent cnewer " .. delta) elseif delta < 0 then vim.cmd("silent colder " .. -delta) end
    vim.fn.setqflist({}, "a", { id = state.qf_id, idx = idx })

    vim.api.nvim_set_current_win(target)
    vim.cmd.buffer(item.bufnr)
    pcall(vim.api.nvim_win_set_cursor, target, { item.lnum, math.max(item.col - 1, 0) })
    vim.cmd("normal! zvzz")
end

-- Status ------------------------------------------------------------------------

function M.summary()
    local parts = {}
    if state.status == "running" then
        parts[#parts + 1] = hl("CompileRunning", spinner[state.frame] .. " running")
    elseif state.status == "ok" then
        parts[#parts + 1] = hl("CompileOk", "✓ done")
    elseif state.status == "fail" then
        parts[#parts + 1] = hl("CompileFail", "✗ exit " .. tostring(state.code or "?"))
    elseif state.status == "stopped" then
        parts[#parts + 1] = hl("CompileWarn", "■ stopped")
    end
    if state.errors > 0 then parts[#parts + 1] = hl("CompileFail", plural(state.errors, "error")) end
    if state.warnings > 0 then parts[#parts + 1] = hl("CompileWarn", plural(state.warnings, "warning")) end
    parts[#parts + 1] = hl("CompileDim", duration(elapsed()))
    return table.concat(parts, hl("CompileDim", "  ·  "))
end

-- Header of the output window.
function M.winbar()
    if not state.cmd then return "" end
    return hl("CompileTitle", " " .. icon .. " ")
        .. hl("CompileCommand", esc(state.cmd))
        .. hl("CompileDim", "   " .. esc(vim.fn.fnamemodify(state.cwd, ":~")))
        .. "%=" .. M.summary() .. " "
end

-- Statusline section: shown while running, or when a failed run's window is hidden.
function M.status()
    if state.status == "running" then
        local cmd = #state.cmd > 24 and state.cmd:sub(1, 23) .. "…" or state.cmd
        return hl("CompileRunning", spinner[state.frame] .. " " .. esc(cmd))
    end
    if state.status == "fail" and not find_win() then
        local n = state.errors + state.warnings
        return hl("CompileFail", "✗ " .. (n > 0 and plural(n, "error") or "compile"))
    end
    return ""
end

-- Setup -------------------------------------------------------------------------

-- Fallbacks for colorschemes that don't define these (ink does).
local function default_highlights()
    local links = {
        CompileTitle = "Title", CompileCommand = "Normal", CompileDim = "Comment",
        CompileRunning = "Constant", CompileOk = "DiagnosticOk", CompileFail = "DiagnosticError",
        CompileWarn = "DiagnosticWarn", CompileLocation = "Underlined",
    }
    for name, link in pairs(links) do
        vim.api.nvim_set_hl(0, name, { link = link, default = true })
    end
end
default_highlights()

local group = vim.api.nvim_create_augroup("config.compile", { clear = true })
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = default_highlights })
vim.api.nvim_create_autocmd("VimLeavePre", { group = group, callback = function() M.stop() end })

local command = vim.api.nvim_create_user_command
command("Compile", function(o)
    if o.args ~= "" then M.run(o.args) else M.prompt() end
end, { nargs = "*", complete = "shellcmdline", desc = "Run a command in compilation mode" })
command("Recompile", M.recompile, { desc = "Run the last compile command again" })
command("CompileStop", M.stop, { desc = "Stop the running compile" })
command("CompileToggle", M.toggle, { desc = "Show/hide the compile output" })
command("CompileZoom", M.zoom, { desc = "Zoom the compile output in/out" })

local map = vim.keymap.set
map("n", "<leader>cc", M.prompt, { desc = "Compile" })
map("n", "<leader>cr", M.recompile, { desc = "Recompile" })
map("n", "<leader>cs", M.stop, { desc = "Stop compile" })
map("n", "<leader>co", M.toggle, { desc = "Toggle compile output" })
map("n", "<leader>cz", M.zoom, { desc = "Zoom compile output" })

return M
