-- Loads every other file in lua/plugins/, alphabetically. Each file is one
-- plugin (or a small group): it calls vim.pack.add() and then configures it.
-- To add a plugin, drop a new file here; to remove one, delete its file and
-- run :lua vim.pack.del({ "<name>" }).
local dir = vim.fn.stdpath("config") .. "/lua/plugins"
local names = {}
for name, type in vim.fs.dir(dir) do
    if type == "file" and name:match("%.lua$") and name ~= "init.lua" then
        names[#names + 1] = name:sub(1, -5)
    end
end
table.sort(names)

for _, name in ipairs(names) do
    local ok, err = pcall(require, "plugins." .. name)
    if not ok then
        vim.notify(("lua/plugins/%s.lua failed:\n%s"):format(name, err), vim.log.levels.ERROR)
    end
end
