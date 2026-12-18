-- Go buffers only. (Tabs/gofmt style come from Neovim's own go ftplugin.)
vim.keymap.set("n", "<leader>gd", function()
    local symbol = vim.fn.input("go doc > ")
    if symbol ~= "" then require("config.util").run_to_scratch({ "go", "doc", symbol }, "go") end
end, { buffer = true, desc = "go doc" })
