-- Neovim 0.12+ config, built on the stock API wherever it can be.
--
--   lua/config/     the editor itself: options, keymaps, statusline, lsp, completion, finding
--   lua/plugins/    one file per plugin; every file in here is loaded automatically
--   lsp/            one file per language server; every file in here is enabled automatically
--   after/ftplugin/ per-filetype tweaks (<filetype>.lua)
--
-- Plugins are managed by the built-in vim.pack (:h vim.pack). Update with
-- :lua vim.pack.update(); versions are pinned in nvim-pack-lock.json.

vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- Experimental built-in message/cmdline UI (no "Press ENTER" prompts).
pcall(function() require("vim._core.ui2").enable({}) end)

require("config.options")
require("config.filetypes")
require("config.keymaps")
require("config.autocmds")
require("plugins")
require("config.statusline")
require("config.statuscolumn")
require("config.completion")
require("config.find")
require("config.compile")
require("config.lsp")
require("config.tmux")
