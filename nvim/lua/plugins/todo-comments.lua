-- Highlights keywords in comments. Searching is stock: <leader>tt greps them into quickfix.
vim.pack.add({ "https://github.com/folke/todo-comments.nvim" })

local keywords = {
    TODO = { icon = "󰄱 ", color = "info", alt = { "todo" } },
    FIXME = { icon = "󰒡 ", color = "error", alt = { "fixme", "fix" } },
    HACK = { icon = "󰒉 ", color = "warning" },
    WARN = { icon = "󰀪 ", color = "warning", alt = { "warning", "warn" } },
    PERF = { icon = "󰅒 ", alt = { "perf", "performance" } },
    THINKABOUT = { icon = "󰌵 ", color = "thinkabout", alt = { "consider", "think about" } },
    NOTE = { icon = "󰎔 ", color = "hint", alt = { "note" } },
    TEST = { icon = "󰙨 ", color = "test", alt = { "test", "testing" } },
    CASE = { icon = "󰠋 ", color = "case", alt = { "case", "cases" } },
    START = { icon = "▶ ", color = "start_block", alt = { "start" } },
    END = { icon = "⏹ ", color = "end_block", alt = { "end" } },
}

require("todo-comments").setup({
    signs = true,
    sign_priority = 8,
    keywords = keywords,
    gui_style = { fg = "NONE", bg = "BOLD" },
    merge_keywords = true,
    highlight = {
        multiline = true,
        multiline_pattern = "^.",
        multiline_context = 10,
        before = "",
        keyword = "wide",
        after = "fg",
        pattern = [[.*<(KEYWORDS)\s*:]], -- keyword must be followed by a colon
        comments_only = true,
        max_line_len = 400,
    },
    colors = {
        error = { "DiagnosticError", "ErrorMsg", "#DC2626" },
        warning = { "DiagnosticWarn", "WarningMsg", "#FBBF24" },
        info = { "DiagnosticInfo", "#2563EB" },
        hint = { "DiagnosticHint", "#10B981" },
        thinkabout = { "Constant", "#A855F7" },
        default = { "Identifier", "#7C3AED" },
        test = { "Identifier", "#FF00FF" },
        case = { "Type", "#06B6D4" },
        start_block = { "String", "#10B981" },
        end_block = { "String", "#EF4444" },
    },
})

vim.keymap.set("n", "<leader>tt", function()
    local pattern = [[\b(]] .. table.concat(vim.tbl_keys(keywords), "|") .. [[)\s*:]]
    require("config.find").grep({ "--", pattern }, "TODOs")
end, { desc = "List TODO comments" })
