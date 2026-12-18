-- Attaches to filetype yaml.ansible (playbooks/ and roles/*/tasks|handlers/, see lua/config/filetypes.lua).
---@type vim.lsp.Config
return {
    cmd = { "ansible-language-server", "--stdio" },
    filetypes = { "yaml.ansible" },
    root_markers = { "ansible.cfg", ".ansible-lint" },
    settings = {
        ansible = {
            python = { interpreterPath = "python3" },
            ansible = { path = "ansible" },
            executionEnvironment = { enabled = false },
            validation = { enabled = true, lint = { enabled = true, path = "ansible-lint" } },
        },
    },
}
