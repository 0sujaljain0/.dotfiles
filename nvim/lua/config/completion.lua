-- Native completion: insert-mode autocomplete (LSP via 'omnifunc' + buffer words)
-- and an auto-popup wildmenu on the command line. LSP side effects (snippets,
-- auto-imports) are enabled per client in lsp.lua.
local map = vim.keymap.set

-- Insert mode
vim.o.autocomplete = true
vim.o.complete = "o,.^10,w^5,b^5,u^3" -- LSP first, then words from open buffers
vim.o.completeopt = "menuone,noselect,popup,fuzzy"
vim.o.shortmess = vim.o.shortmess .. "c"

local function pum_selected()
    return vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected ~= -1
end

map("i", "<Tab>", function()
    if vim.fn.pumvisible() == 1 then return "<C-n>" end
    if vim.snippet.active({ direction = 1 }) then return "<Cmd>lua vim.snippet.jump(1)<CR>" end
    return "<Tab>"
end, { expr = true, desc = "Next completion / snippet field" })

map("i", "<S-Tab>", function()
    if vim.fn.pumvisible() == 1 then return "<C-p>" end
    if vim.snippet.active({ direction = -1 }) then return "<Cmd>lua vim.snippet.jump(-1)<CR>" end
    return "<S-Tab>"
end, { expr = true, desc = "Previous completion / snippet field" })

map("i", "<CR>", function()
    return pum_selected() and "<C-y>" or "<CR>"
end, { expr = true, desc = "Accept completion or newline" })

-- Command line
vim.o.wildmode = "noselect:lastused,full"
vim.o.wildoptions = "pum,fuzzy"

local cmdline_group = vim.api.nvim_create_augroup("config.cmdline-complete", { clear = true })
local prompted -- prompt text 'wildchar' was last pressed for

vim.api.nvim_create_autocmd("CmdlineChanged", {
    group = cmdline_group,
    pattern = { ":", "/", "?", "@" }, -- "@": input() prompts, e.g. :Compile
    callback = function()
        if vim.fn.getcmdtype() ~= "@" then
            vim.fn.wildtrigger()
            return -- (returning a truthy value, even 0, would delete this autocmd)
        end
        -- wildtrigger() is a no-op in input() prompts, so press 'wildchar' instead:
        --   * only in prompts that have completion (elsewhere it would type a Tab)
        --   * once per text change (a Tab with no matches fires this event again)
        --   * only once no keys are waiting, so it never lands between keys still to
        --     be processed (fast typing, a prompt's default text, a quick <CR>)
        --   * as if typed ("t"): 'wildchar' isn't recognized when fed by a script
        local line = vim.fn.getcmdline()
        if line == prompted or line:sub(-1) == "\t" then return end
        if vim.fn.getcmdcompltype() == "" or vim.fn.wildmenumode() == 1 then return end
        if vim.fn.getchar(1) ~= 0 then return end -- more keys queued: the next change will handle it
        prompted = line
        vim.api.nvim_feedkeys(vim.fn.nr2char(vim.o.wildchar), "nt", false)
    end,
})
vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = cmdline_group,
    callback = function() prompted = nil end,
})

-- Keep <Up>/<Down> for history while the popup is open.
map("c", "<Up>", function() return vim.fn.wildmenumode() == 1 and "<C-e><Up>" or "<Up>" end, { expr = true })
map("c", "<Down>", function() return vim.fn.wildmenumode() == 1 and "<C-e><Down>" or "<Down>" end, { expr = true })
