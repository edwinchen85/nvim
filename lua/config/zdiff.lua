-- Helpers for zdiff (plugins/zdiff), kept pure so checks/zdiff.lua can run them.
local M = {}

local vue = require("config.vue_blocks")

-- zdiff's syntax.lua picks a file's language from its path (`language_for_path`),
-- so each Vue block becomes a fake file whose extension names the block's language.
local EXT = {
    html = "html",
    typescript = "ts",
    javascript = "js",
    typescriptreact = "tsx",
    javascriptreact = "jsx",
    css = "css",
    scss = "scss",
    less = "less",
    sass = "sass",
    stylus = "styl",
    pug = "pug",
}

-- Vue's highlights query only covers the SFC tag structure, and a hunk rarely
-- holds the block tag that would trigger an injection. Split every .vue hunk
-- into runs of one block language (config/vue_blocks, shared with the fugitive
-- diff injections) and hand each run to zdiff as its own file.
-- `files` and `patch_rows` are zdiff's model.files and rendered.patch_rows.
function M.split_vue(files, patch_rows)
    local out_files, out_rows = {}, {}
    for i, file in ipairs(files) do
        local rows = patch_rows[i]
        if not (rows and file.path:match("%.vue$")) then
            out_files[#out_files + 1] = file
            out_rows[#out_files] = rows
        else
            for h, hunk in ipairs(file.patch or {}) do
                local block, run = nil, nil
                for l, line in ipairs(hunk.lines) do
                    local lang
                    lang, block = vue.step(block, line.text)
                    if not lang then
                        run = nil
                    else
                        if not run or run.lang ~= lang then
                            run = { lang = lang, lines = {}, rows = {} }
                            out_files[#out_files + 1] =
                                { path = "zdiff-vue." .. (EXT[lang] or lang), patch = { { lines = run.lines } } }
                            out_rows[#out_files] = { run.rows }
                        end
                        run.lines[#run.lines + 1] = line
                        run.rows[#run.rows + 1] = rows[h] and rows[h][l]
                    end
                end
            end
        end
    end
    return out_files, out_rows
end

-- "path:3, 5-7" for the source lines behind diff buffer lines. `sources` are
-- zdiff's rendered.sources entries ({ path, line, deleted }) or nil per line.
-- Returns nil and a reason when there is nothing to refer to.
function M.ref(sources)
    local path, ranges = nil, {}
    for _, s in ipairs(sources) do
        if not s then
            return nil, "not a diff line"
        end
        if path and s.path ~= path then
            return nil, "selection spans multiple files"
        end
        path = s.path
        if not s.deleted and s.line then
            local last = ranges[#ranges]
            if last and s.line == last[2] + 1 then
                last[2] = s.line
            elseif not (last and s.line == last[2]) then
                ranges[#ranges + 1] = { s.line, s.line }
            end
        end
    end
    if #ranges == 0 then
        return nil, "no addition or context lines in selection"
    end
    local parts = {}
    for _, r in ipairs(ranges) do
        parts[#parts + 1] = r[1] == r[2] and tostring(r[1]) or (r[1] .. "-" .. r[2])
    end
    return path .. ":" .. table.concat(parts, ", ")
end

return M
