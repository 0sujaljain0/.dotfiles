vim.filetype.add({
    extension = {
        gotmpl = "helm",
        templ = "templ",
    },
    pattern = {
        -- Helm charts
        [".*/templates/.*%.yaml"] = "helm",
        [".*/templates/.*%.tpl"] = "helm",
        ["helmfile.*%.yaml"] = "helm",
        -- Ansible (so ansiblels attaches)
        [".*/playbooks/.*%.ya?ml"] = "yaml.ansible",
        [".*/roles/.*/tasks/.*%.ya?ml"] = "yaml.ansible",
        [".*/roles/.*/handlers/.*%.ya?ml"] = "yaml.ansible",
    },
})

-- Compound YAML filetypes still use the yaml treesitter parser.
vim.treesitter.language.register("yaml", { "yaml.ansible", "yaml.docker-compose", "yaml.gitlab" })
