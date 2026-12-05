-- Pure check for config/zdiff: the Vue hunk split and the file:line reference.
--
--   nvim -l lua/config/checks/zdiff.lua

local z = require("config.zdiff")

-- ref: ranges merge, deleted lines are skipped, files must match
local function src(line, deleted, path)
    return { path = path or "a.lua", line = line, deleted = deleted }
end
assert(z.ref({ src(3) }) == "a.lua:3", "single")
assert(z.ref({ src(3), src(4), src(9, true), src(5), src(8) }) == "a.lua:3-5, 8", "ranges")
assert(select(2, z.ref({ src(3, true) })) == "no addition or context lines in selection", "only deleted")
assert(select(2, z.ref({ src(3), src(4, false, "b.lua") })) == "selection spans multiple files", "two files")
assert(select(2, z.ref({ src(3), false })) == "not a diff line", "header")

-- split_vue: runs of one block language become fake files, rows follow lines
local function l(text, kind)
    return { text = text, kind = kind or "context" }
end
local files = {
    { path = "x.lua", patch = {} },
    {
        path = "C.vue",
        patch = {
            { lines = { l("const a = 1", "add"), l("</script>"), l(""), l("<style>"), l(".a {}", "delete") } },
        },
    },
    { path = "D.vue", patch = {} }, -- collapsed: no rows
}
local rows = { { { 1 } }, { { 10, 11, 12, 13, 14 } } }
local f, r = z.split_vue(files, rows)
local got = {}
for i, file in ipairs(f) do
    local lines = file.patch[1] and file.patch[1].lines or {}
    got[#got + 1] = file.path .. "=" .. #lines .. ":" .. table.concat(r[i] and r[i][1] or {}, ",")
end
assert(
    table.concat(got, " ")
        == "x.lua=0:1 zdiff-vue.ts=1:10 zdiff-vue.html=1:11 zdiff-vue.html=1:13 zdiff-vue.css=1:14 D.vue=0:",
    table.concat(got, " ")
)

print("ok")
