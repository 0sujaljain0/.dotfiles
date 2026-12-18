-- Native LSP. Servers are configured in lsp/<name>.lua (:h lsp-config) and every
-- file there is enabled. Server binaries must be on PATH (brew/go/npm install).
-- Built-in keymaps: K hover, grn rename, grr references, gra code action,
-- gri implementation, grt type definition, gO document symbols, <C-s> signature help.
local map = vim.keymap.set

local servers = {}
for name, type in vim.fs.dir(vim.fn.stdpath("config") .. "/lsp") do
    if type == "file" and name:match("%.lua$") then servers[#servers + 1] = name:sub(1, -5) end
end
vim.lsp.enable(servers)
require("config.kubeschema") -- defines :KubeSchema; yamlls hooks in on attach

-- Say once, at startup, which enabled servers have no binary on PATH.
vim.schedule(function()
    local missing = {}
    for _, name in ipairs(servers) do
        local cmd = (vim.lsp.config[name] or {}).cmd
        if type(cmd) == "table" and vim.fn.executable(cmd[1]) == 0 then
            missing[#missing + 1] = ("%s (%s)"):format(name, cmd[1])
        end
    end
    if #missing > 0 then
        vim.notify("LSP servers not installed:\n  " .. table.concat(missing, "\n  "), vim.log.levels.WARN)
    end
end)

local S = vim.diagnostic.severity
vim.diagnostic.config({
    -- Other lines: the worst message only, first line, trimmed, with a "+N" count.
    virtual_text = {
        current_line = false,
        spacing = 4,
        prefix = "●",
        format = function(d)
            local on_line = vim.diagnostic.get(d.bufnr, { lnum = d.lnum })
            local worst = on_line[1]
            for _, o in ipairs(on_line) do
                if o.severity < worst.severity then worst = o end
            end
            if d.severity ~= worst.severity or d.message ~= worst.message or d.col ~= worst.col then
                return nil -- hide everything but the worst one
            end
            local msg = vim.split(d.message, "\n")[1]
            if vim.fn.strchars(msg) > 60 then msg = vim.fn.strcharpart(msg, 0, 59) .. "…" end
            return #on_line > 1 and ("%s  +%d"):format(msg, #on_line - 1) or msg
        end,
    },
    -- Cursor line: the full messages, wrapped underneath.
    virtual_lines = { current_line = true },
    float = { source = true },
    signs = { text = { [S.ERROR] = "\u{f057}", [S.WARN] = "\u{f071}", [S.INFO] = "\u{f05a}", [S.HINT] = "\u{f0335}" } },
    underline = true,
    update_in_insert = false,
    severity_sort = true,
})

vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("config.lsp", { clear = true }),
    callback = function(ev)
        local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

        -- Popup on trigger characters (e.g. "."), and snippet/import side effects on accept.
        if client:supports_method("textDocument/completion") then
            vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
        end

        -- Faintly highlight other uses of the symbol under the cursor once it rests.
        if client:supports_method("textDocument/documentHighlight") then
            local hl_group = vim.api.nvim_create_augroup("config.lsp.highlight." .. ev.buf, { clear = true })
            vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
                group = hl_group,
                buffer = ev.buf,
                callback = vim.lsp.buf.document_highlight,
            })
            vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
                group = hl_group,
                buffer = ev.buf,
                callback = vim.lsp.buf.clear_references,
            })
        end

        local function bmap(mode, lhs, rhs, desc)
            map(mode, lhs, rhs, { buffer = ev.buf, desc = "LSP: " .. desc })
        end
        bmap("n", "gd", vim.lsp.buf.definition, "Go to definition")
        bmap("n", "[d", vim.diagnostic.open_float, "Line diagnostics")
        bmap({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "Code action")
        bmap("n", "<leader>rn", vim.lsp.buf.rename, "Rename symbol")
        bmap("n", "<leader>td", vim.lsp.buf.type_definition, "Type definition")
        bmap("n", "<leader>ih", function()
            vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }), { bufnr = ev.buf })
        end, "Toggle inlay hints")
    end,
})
