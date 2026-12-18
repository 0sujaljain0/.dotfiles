-- General keymaps. Feature keymaps live next to their feature
-- (find.lua, lsp.lua, tmux.lua, lua/plugins/*.lua, after/ftplugin/*.lua).
local map = vim.keymap.set

map("i", "<C-c>", "<Esc>")

-- Command line: <C-b>/<C-f> jump words. The built-ins they replace move:
-- the command-line window (full normal mode) to <C-e>, end of line to <C-a>;
-- start of line stays on <Home>.
-- The completion popup is open most of the time while typing; close it first
-- (keeping what's typed, or the highlighted match) so the keys move the cursor.
local function cmd_move(key)
    return function() return (vim.fn.wildmenumode() == 1 and "<C-y>" or "") .. key end
end
map("c", "<C-b>", cmd_move("<S-Left>"), { expr = true, desc = "Word back" })
map("c", "<C-f>", cmd_move("<S-Right>"), { expr = true, desc = "Word forward" })
map("c", "<C-a>", cmd_move("<End>"), { expr = true, desc = "End of line" })
map("c", "<C-e>", function()
    -- With the completion popup open, <C-e> keeps its built-in "dismiss".
    return vim.fn.wildmenumode() == 1 and "<C-e>" or "<C-f>"
end, { expr = true, desc = "Edit command line in a window" })

-- Editing
map("n", "<leader>sa", "ggVG", { desc = "Select all" })
map("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up" })
map("x", "<leader>p", [["_dP]], { desc = "Paste without losing register" })
map({ "n", "v" }, "<leader>y", [["+y]], { desc = "Yank to clipboard" })
map("n", "<leader>Y", [["+Y]], { desc = "Yank line to clipboard" })
map("n", "<leader>st", "I~<C-c>A~<C-c>", { desc = "Wrap line in ~" })

-- Scrolling stays centered
map("n", "<C-d>", "<C-d>zz")
map("n", "<C-u>", "<C-u>zz")

-- Quickfix
map("n", "<M-J>", "<cmd>cnext<CR>zz", { desc = "Next quickfix item" })
map("n", "<M-K>", "<cmd>cprev<CR>zz", { desc = "Previous quickfix item" })
map("n", "<leader>cqf", function() vim.fn.setqflist({}) end, { desc = "Clear quickfix list" })

-- Built-in optional packages: :Undotree, :DiffTool {left} {right}
vim.cmd.packadd("nvim.undotree")
vim.cmd.packadd("nvim.difftool")
map("n", "<leader>u", "<cmd>Undotree<CR>", { desc = "Toggle undo tree" })

-- Shell
map("n", "<C-y>", "<cmd>silent !tmux neww tmux-sessionizer<CR>", { desc = "tmux sessionizer" })
map("n", "<leader>pc", function()
    -- Prefill ":! <file>" with the cursor right after "!".
    local file = vim.fn.expand("%")
    vim.api.nvim_feedkeys(":! " .. file .. string.rep(vim.keycode("<Left>"), #file + 1), "n", false)
end, { desc = "Shell command on current file" })
-- make targets run in compilation mode (lua/config/compile.lua): errors become links.
map("n", "<leader>bp", function() require("config.compile").run("make build") end, { desc = "make build" })
map("n", "<leader>rp", function() require("config.compile").run("make run") end, { desc = "make run" })
map("n", "<leader>wp", function() require("config.compile").run("make watch") end, { desc = "make watch" })

-- Session
map("n", "<leader>eq", "<cmd>wqa!<CR>", { desc = "Write all and quit" })
map("n", "<leader>rcs", function() vim.cmd.colorscheme(vim.g.colors_name) end, { desc = "Reload colorscheme" })
