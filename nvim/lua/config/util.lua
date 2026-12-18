local M = {}

--- Run a shell command and show its output in a vertical scratch split.
function M.run_to_scratch(cmd, filetype)
    local lines = vim.split(vim.fn.system(cmd), "\n")
    vim.cmd.vnew()
    local buf = vim.api.nvim_get_current_buf()
    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].filetype = filetype or ""
    vim.bo[buf].modifiable = false
end

return M
