-- Neovim bundles parsers for c, lua, markdown, query, vim and vimdoc only;
-- nvim-treesitter (main branch) installs the rest. Highlighting itself is stock.
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(ev)
        if ev.data.spec.name == "nvim-treesitter" and ev.data.kind == "update" then
            if not ev.data.active then vim.cmd.packadd("nvim-treesitter") end
            vim.cmd("TSUpdate")
        end
    end,
})

vim.pack.add({
    { src = "https://github.com/nvim-treesitter/nvim-treesitter", version = "main" },
    "https://github.com/nvim-treesitter/nvim-treesitter-context",
})

require("nvim-treesitter").install({
    "go", "bash", "yaml", "helm", "json", "toml", "hcl", "terraform",
    "javascript", "typescript", "tsx", "html", "css",
    "rust", "python", "markdown", "markdown_inline",
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("config.treesitter", { clear = true }),
    callback = function() pcall(vim.treesitter.start) end,
})

-- Sticky header showing the function/class the cursor is in.
require("treesitter-context").setup({ max_lines = 3, trim_scope = "outer", mode = "cursor" })
