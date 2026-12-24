local o = vim.opt

-- Look
o.number = true
o.relativenumber = true
o.cursorline = true
o.cursorlineopt = "number" -- highlight only the current line number
o.signcolumn = "yes"
-- Block cursor, except a thick underline while inserting text. Terminals ignore
-- the 20%: the thickness is the terminal's (adjust-cursor-thickness in
-- ghostty/config, cursor_underline_thickness in kitty.conf).
o.guicursor = "n-v-c-sm-r-cr-o:block,i-ci-ve:hor20"
o.termguicolors = true
o.winborder = "single" -- every floating window (hover, signature, diagnostics)
o.pumborder = "single" -- the completion menu
o.pumheight = 12
o.laststatus = 3 -- one global statusline
o.showmode = false -- the statusline shows the mode
o.list = true
o.listchars = { tab = "  ", eol = "↵", trail = "·", nbsp = "␣" } -- leadmultispace is set per buffer, see autocmds.lua
o.fillchars = { eob = " ", fold = " ", foldopen = "\u{f078}", foldclose = "\u{f054}", foldsep = " ", diff = "╱" }
o.diffopt:append("algorithm:histogram") -- inline:char and linematch are already 0.12 defaults

-- Windows and scrolling
o.splitright = true
o.splitbelow = true
o.scrolloff = 8
o.sidescrolloff = 8
o.smoothscroll = true -- scroll wrapped lines by screen line, not whole line

-- Wrapping
o.wrap = true
o.linebreak = true
o.breakindent = true
o.textwidth = 120

-- Indentation
o.tabstop = 4
o.softtabstop = 4
o.shiftwidth = 4
o.expandtab = true
o.smartindent = true

-- Folding (treesitter, falls back to no folds without a parser)
o.foldmethod = "expr"
o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
o.foldtext = "" -- keep the folded line syntax highlighted
o.foldcolumn = "0"
o.foldlevel = 3
o.foldlevelstart = 1
o.foldnestmax = 4

-- Search
o.hlsearch = false
o.incsearch = true
o.ignorecase = true
o.smartcase = true
o.inccommand = "split" -- live preview of :s

-- Files
o.clipboard = "unnamedplus"
o.swapfile = false
o.backup = false
o.undofile = true
o.undodir = vim.env.HOME .. "/.vim/undodir"
o.autoread = true
o.confirm = true
o.updatetime = 250

-- Make NVM's newest node visible to subprocesses (language servers, markdown-preview).
local nvm = vim.fn.glob(vim.env.HOME .. "/.nvm/versions/node/v*/bin", false, true)
if #nvm > 0 then
    vim.env.PATH = nvm[#nvm] .. ":" .. vim.env.PATH
end
