-- Flashes the text touched by undo/redo/paste/search/comment/yank.
vim.pack.add({ "https://github.com/y3owk1n/undo-glow.nvim" })

local glow = require("undo-glow")

glow.setup({
    animation = { enabled = true, duration = 300, animation_type = "zoom", window_scoped = true },
    highlights = {
        undo = { hl_color = { bg = "#693232" } },
        redo = { hl_color = { bg = "#2F4640" } },
        yank = { hl_color = { bg = "#7A683A" } },
        paste = { hl_color = { bg = "#325B5B" } },
        search = { hl_color = { bg = "#5C475C" } },
        comment = { hl_color = { bg = "#7A5A3D" } },
        cursor = { hl_color = { bg = "#793D54" } },
    },
    priority = 2048 * 3,
})

local strobe = { animation = { animation_type = "strobe" } }
local map = vim.keymap.set
map("n", "u", glow.undo, { desc = "Undo" })
map("n", "U", glow.redo, { desc = "Redo" })
map("n", "p", glow.paste_below, { desc = "Paste below" })
map("n", "P", glow.paste_above, { desc = "Paste above" })
map("n", "n", function() glow.search_next(strobe) end, { desc = "Next match" })
map("n", "N", function() glow.search_prev(strobe) end, { desc = "Previous match" })
map("n", "*", function() glow.search_star(strobe) end, { desc = "Search word forward" })
map("n", "#", function() glow.search_hash(strobe) end, { desc = "Search word backward" })
map({ "n", "x" }, "gc", function()
    local pos = vim.fn.getpos(".") -- keep the cursor where it was
    vim.schedule(function() vim.fn.setpos(".", pos) end)
    return glow.comment()
end, { expr = true, desc = "Toggle comment" })
map("o", "gc", glow.comment_textobject, { desc = "Comment textobject" })
map("n", "gcc", glow.comment_line, { expr = true, desc = "Toggle comment line" })

local group = vim.api.nvim_create_augroup("config.undo-glow", { clear = true })
vim.api.nvim_create_autocmd("TextYankPost", { group = group, callback = function() glow.yank() end })
vim.api.nvim_create_autocmd("CursorMoved", {
    group = group,
    callback = function() glow.cursor_moved({ animation = { animation_type = "slide" } }) end,
})
vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = group,
    pattern = { "/", "?" },
    callback = function() glow.search_cmd({ animation = { animation_type = "fade" } }) end,
})
