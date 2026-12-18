vim.pack.add({
    "https://github.com/tpope/vim-fugitive",
    "https://github.com/rbong/vim-flog", -- :Flog commit graph
    "https://github.com/lewis6991/gitsigns.nvim",
})

local map = vim.keymap.set
map("n", "<leader>gs", vim.cmd.Git, { desc = "Git status" })
map("n", "<leader>gb", "<cmd>Git blame<CR>", { desc = "Git blame" })
map("n", "<leader>gP", "<cmd>Git push<CR>", { desc = "Git push" })

require("gitsigns").setup({
    signs = {
        add = { text = "▎" },
        change = { text = "▎" },
        delete = { text = "▁" },
        topdelete = { text = "▔" },
        changedelete = { text = "▎" },
        untracked = { text = "┆" },
    },
})
