-- Kubernetes schemas (built-in kinds and CRDs) are picked per file from its
-- apiVersion/kind by lua/config/kubeschema.lua.
---@type vim.lsp.Config
return {
    cmd = { "yaml-language-server", "--stdio" },
    filetypes = { "yaml", "yaml.docker-compose", "yaml.gitlab" },
    root_markers = { ".git" },
    settings = {
        redhat = { telemetry = { enabled = false } },
        yaml = {
            schemas = {
                ["http://json.schemastore.org/chart"] = "Chart.yaml",
            },
        },
    },
    on_attach = function(client, bufnr)
        require("config.kubeschema").attach(client, bufnr)
    end,
}
