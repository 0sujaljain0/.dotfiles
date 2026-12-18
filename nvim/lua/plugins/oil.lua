vim.pack.add({
    -- Fork with a fix for :restart / session restore stamping filetype=oil onto
    -- a real file (oil ran its load autocmds in an unrelated window). Switch back
    -- to "https://github.com/stevearc/oil.nvim" once the upstream PR is merged.
    { src = "https://github.com/0sujaljain0/oil.nvim", version = "fix/session-restore-wrong-buffer" },
    "https://github.com/nvim-mini/mini.icons",
})

require("mini.icons").setup()

-- Only what differs from oil's defaults (:h oil-config).
require("oil").setup({
    columns = { "icon", "size" },
    view_options = { show_hidden = true },
    float = { border = "single" },
    keymaps = {
        ["<leader>ov"] = { "actions.select", opts = { vertical = true }, mode = "n" },
        ["<leader>oh"] = { "actions.select", opts = { horizontal = true }, mode = "n" },
        ["<C-h>"] = false, -- keep window/tmux navigation
        ["<C-l>"] = false,
    },
})

vim.keymap.set("n", "<leader>pv", function()
    require("oil").toggle_float(vim.fn.expand("%:p:h"))
end, { desc = "File explorer (oil)" })
