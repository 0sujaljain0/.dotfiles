vim.pack.add({ { src = "https://github.com/obsidian-nvim/obsidian.nvim", version = vim.version.range("*") } })

-- Set up on the first markdown buffer rather than at startup.
vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.obsidian", { clear = true }),
    pattern = "markdown",
    callback = function()
        vim.opt_local.conceallevel = 2 -- obsidian's UI needs 1 or 2
        if package.loaded["obsidian"] then return end
        require("obsidian").setup({
            legacy_commands = false,
            workspaces = {
                { name = "gettinshitdun.blog", path = "~/main/obsidian_vaults/blog/content/" },
                { name = "personal", path = "~/main/obsidian_vaults/obsidian/" },
            },
        })
    end,
})
