-- <C-h/j/k/l> move between Neovim windows and, at the edge, tmux panes.
-- The tmux side (sending these keys to Neovim when it is focused) comes from
-- the christoomey/vim-tmux-navigator tmux plugin in tmux.conf.
local tmux_dir = { h = "L", j = "D", k = "U", l = "R" }

for key, dir in pairs(tmux_dir) do
    vim.keymap.set("n", "<C-" .. key .. ">", function()
        local win = vim.api.nvim_get_current_win()
        vim.cmd.wincmd(key)
        if vim.env.TMUX and win == vim.api.nvim_get_current_win() then
            vim.system({ "tmux", "select-pane", "-" .. dir })
        end
    end, { desc = "Window/tmux pane " .. key })
end
