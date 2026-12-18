---@type vim.lsp.Config
return {
    cmd = { "helm_ls", "serve" },
    filetypes = { "helm", "yaml.helm-values" },
    root_markers = { "Chart.yaml" },
    settings = {
        ["helm-ls"] = {
            yamlls = { enabled = true, path = "yaml-language-server" },
        },
    },
}
