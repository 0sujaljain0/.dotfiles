local group = vim.api.nvim_create_augroup("config", { clear = true })
local autocmd = function(event, opts)
    vim.api.nvim_create_autocmd(event, vim.tbl_extend("force", { group = group }, opts))
end

autocmd("TermOpen", {
    desc = "No line numbers in terminals",
    callback = function()
        vim.wo.number = false
        vim.wo.relativenumber = false
        vim.wo.signcolumn = "no"
    end,
})

autocmd({ "BufWinEnter", "OptionSet" }, {
    desc = "Indent guides that follow the buffer's shiftwidth",
    callback = function(ev)
        if ev.event == "OptionSet" and ev.match ~= "shiftwidth" then return end
        local sw = vim.fn.shiftwidth()
        local lcs = vim.opt_local.listchars:get()
        lcs.leadmultispace = "│" .. string.rep(" ", math.max(sw - 1, 0))
        vim.opt_local.listchars = lcs
    end,
})

autocmd("BufReadPost", {
    desc = "Reopen files at the last cursor position",
    callback = function(ev)
        local mark = vim.api.nvim_buf_get_mark(ev.buf, '"')
        if mark[1] > 1 and mark[1] <= vim.api.nvim_buf_line_count(ev.buf) then
            pcall(vim.api.nvim_win_set_cursor, 0, mark)
        end
    end,
})

autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
    desc = "Pick up changes made outside Neovim (autoread)",
    command = "checktime",
})

autocmd("VimResized", {
    desc = "Keep splits equal when the terminal is resized",
    command = "tabdo wincmd =",
})
