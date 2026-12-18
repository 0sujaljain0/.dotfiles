vim.pack.add({ "https://github.com/oskarnurm/koda.nvim" })

require("koda").setup({
    transparent = true,
    theme = { dark = "dark", light = "light" }, -- variants: dark, light, moss, glade
    auto = true, -- only load highlights for installed plugins (vim.pack aware)
    cache = true,
    styles = {
        functions = { bold = false },
        keywords = { bold = true },
        keyword_return = { bold = true },
    },
    colors = {
        keyword = "#FAD33B",
        keyword_return = "#FAD33B",
    },
    on_highlights = function(hl, c)
        -- hl.LineNr = { fg = c.info }
    end,
})

-- Active theme: colors/ink.lua (stock, no plugin). koda stays installed for :colorscheme koda.
vim.cmd.colorscheme("ink")
