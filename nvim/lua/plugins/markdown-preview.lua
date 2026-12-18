-- :MarkdownPreview / :MarkdownPreviewToggle in the browser.
--
-- Runs from the plugin's prebuilt server binary (app/bin/), downloaded from its
-- GitHub release on install/update. No npm: the global npm registry here is a
-- company mirror that doesn't carry the plugin's dependencies.
vim.api.nvim_create_autocmd("PackChanged", {
    callback = function(ev)
        if ev.data.spec.name ~= "markdown-preview.nvim" or ev.data.kind == "delete" then return end
        local app = ev.data.path .. "/app"
        local pkg = vim.json.decode(table.concat(vim.fn.readfile(ev.data.path .. "/package.json"), ""))
        vim.system({ "bash", "install.sh", "v" .. pkg.version }, { cwd = app, text = true }, function(out)
            vim.schedule(function()
                if out.code == 0 then
                    vim.notify("markdown-preview: server binary installed")
                else
                    vim.notify("markdown-preview: install failed\n" .. (out.stderr or ""), vim.log.levels.ERROR)
                end
            end)
        end)
    end,
})

vim.pack.add({ "https://github.com/iamcco/markdown-preview.nvim" })
