-- Kubernetes schemas for yamlls, chosen per file from its apiVersion/kind.
--
--   built-in kinds  -> yannh/kubernetes-json-schema (strict: unknown fields are errors)
--   CRDs            -> datreeio/CRDs-catalog (Argo, cert-manager, Istio, Gateway API, ...)
--
-- Files with several kinds (Deployment + Service + ...) get a generated schema
-- that applies the right one to each document. Kinds with no published schema
-- (internal CRDs) are skipped rather than reported as errors.
-- Re-evaluated on save. :KubeSchema shows what the current buffer uses.
local M = {}

local CORE_URL = "https://raw.githubusercontent.com/yannh/kubernetes-json-schema/master/master-standalone-strict/"
local CRD_URL = "https://raw.githubusercontent.com/datreeio/CRDs-catalog/main/"

local core_groups = {}
for _, g in ipairs({
    "", "apps", "batch", "autoscaling", "policy",
    "networking.k8s.io", "rbac.authorization.k8s.io", "storage.k8s.io", "apiextensions.k8s.io",
    "admissionregistration.k8s.io", "scheduling.k8s.io", "coordination.k8s.io", "node.k8s.io",
    "discovery.k8s.io", "certificates.k8s.io", "events.k8s.io", "flowcontrol.apiserver.k8s.io",
    "apiregistration.k8s.io",
}) do
    core_groups[g] = true
end

--- Schema URL for an apiVersion/kind pair.
function M.url(api_version, kind)
    local group, version = api_version:match("^(.+)/([^/]+)$")
    if not group then group, version = "", api_version end
    kind = kind:lower()
    if core_groups[group] then
        local short = group:match("^[^.]*") -- networking.k8s.io -> networking
        return CORE_URL .. kind .. (short ~= "" and ("-" .. short) or "") .. "-" .. version .. ".json"
    end
    return CRD_URL .. group .. "/" .. kind .. "_" .. version .. ".json"
end

local function clean(value)
    value = value:gsub("%s+#.*$", "")
    value = value:gsub("^[\"'](.*)[\"']$", "%1")
    return vim.trim(value)
end

--- Top-level apiVersion/kind of every document in the buffer.
function M.resources(bufnr)
    local docs, cur = {}, {}
    local function flush()
        if cur.apiVersion and cur.kind then docs[#docs + 1] = cur end
        cur = {}
    end
    for _, line in ipairs(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)) do
        if line:match("^%-%-%-") then
            flush()
        else
            local key, value = line:match("^(%a+):%s*(.-)%s*$")
            if (key == "apiVersion" or key == "kind") and value ~= "" then cur[key] = clean(value) end
        end
    end
    flush()
    return docs
end

-- url -> true (published) / false (404). Unknown on network errors, retried next time.
local exists = {}

local function check(urls, done)
    local pending = 0
    for _, url in ipairs(urls) do
        if exists[url] == nil then
            pending = pending + 1
            vim.system({ "curl", "-sfIL", "--max-time", "5", "-o", "/dev/null", url }, {}, function(res)
                if res.code == 0 then
                    exists[url] = true
                elseif res.code == 22 then
                    exists[url] = false
                end
                pending = pending - 1
                if pending == 0 then vim.schedule(done) end
            end)
        end
    end
    if pending == 0 then done() end
end

-- One schema for a multi-kind file: each document is validated by its own kind.
local function combined(docs)
    local key = table.concat(vim.tbl_map(function(d) return d.url end, docs), "\n")
    local path = vim.fn.stdpath("cache") .. "/kubeschema/" .. vim.fn.sha256(key):sub(1, 16) .. ".json"
    if vim.fn.filereadable(path) == 0 then
        vim.fn.mkdir(vim.fs.dirname(path), "p")
        local branches = {}
        for _, d in ipairs(docs) do
            branches[#branches + 1] = {
                ["if"] = {
                    properties = { apiVersion = { const = d.apiVersion }, kind = { const = d.kind } },
                    required = { "apiVersion", "kind" },
                },
                ["then"] = { ["$ref"] = d.url },
            }
        end
        vim.fn.writefile({ vim.json.encode({ allOf = branches }) }, path)
    end
    return vim.uri_from_fname(path)
end

local assigned = {} -- buffer uri -> schema url
local base_schemas -- the static schemas from lsp/yamlls.lua

local function push(client)
    base_schemas = base_schemas or vim.deepcopy(client.settings.yaml.schemas or {})
    local schemas = vim.deepcopy(base_schemas)
    for uri, url in pairs(assigned) do
        local globs = schemas[url]
        if type(globs) == "string" then globs = { globs } end
        globs = globs or {}
        globs[#globs + 1] = uri
        schemas[url] = globs
    end
    client.settings.yaml.schemas = schemas
    client:notify("workspace/didChangeConfiguration", { settings = client.settings })
end

function M.update(client, bufnr)
    local uri = vim.uri_from_bufnr(bufnr)
    local docs, seen = {}, {}
    for _, r in ipairs(M.resources(bufnr)) do
        r.url = M.url(r.apiVersion, r.kind)
        if not seen[r.url] then
            seen[r.url] = true
            docs[#docs + 1] = r
        end
    end

    check(vim.tbl_map(function(d) return d.url end, docs), function()
        docs = vim.tbl_filter(function(d) return exists[d.url] end, docs)
        local url = #docs == 1 and docs[1].url or (#docs > 1 and combined(docs) or nil)
        if vim.api.nvim_buf_is_valid(bufnr) then
            vim.b[bufnr].kube_schema = #docs > 0 and {
                kinds = vim.tbl_map(function(d) return d.apiVersion .. " " .. d.kind end, docs),
                url = url,
            } or nil
        end
        if assigned[uri] == url then return end
        assigned[uri] = url
        push(client)
    end)
end

--- Called from lsp/yamlls.lua for every YAML buffer yamlls attaches to.
function M.attach(client, bufnr)
    M.update(client, bufnr)
    vim.api.nvim_create_autocmd("BufWritePost", {
        group = vim.api.nvim_create_augroup("config.kubeschema." .. bufnr, { clear = true }),
        buffer = bufnr,
        callback = function() M.update(client, bufnr) end,
    })
end

vim.api.nvim_create_user_command("KubeSchema", function()
    if #vim.lsp.get_clients({ bufnr = 0, name = "yamlls" }) == 0 then
        vim.notify(
            ("yamlls is not attached (filetype: %s). It runs on yaml files and needs yaml-language-server on PATH."):format(vim.bo.filetype),
            vim.log.levels.WARN
        )
        return
    end
    local s = vim.b.kube_schema
    if not s then
        vim.notify("No Kubernetes schema for this buffer (no apiVersion/kind, or not in the catalogs)", vim.log.levels.INFO)
        return
    end
    vim.notify(table.concat(s.kinds, "\n") .. "\n→ " .. s.url, vim.log.levels.INFO)
end, { desc = "Show the Kubernetes schema yamlls uses for this buffer" })

return M
