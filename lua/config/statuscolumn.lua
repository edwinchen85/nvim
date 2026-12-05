-- Left gutter drawn by hand so a git sign and any other sign (diagnostic,
-- breakpoint) share the one 2-cell sign column: git bar in the left cell, the
-- other sign's icon in the right. Natively a sign owns both cells, so the two
-- on one line need 'signcolumn' two signs wide.
local M = {}

---@class config.statuscolumn.Sign
---@field git boolean
---@field text string
---@field hl? string
---@field priority integer

local function cell(sign)
    local char = vim.fn.strcharpart(vim.trim(sign.text), 0, 1):gsub("%%", "%%%%")
    return (sign.hl and "%#" .. sign.hl .. "#" or "") .. char .. "%#SignColumn#"
end

local function wide(sign)
    return vim.fn.strdisplaywidth(vim.fn.strcharpart(vim.trim(sign.text), 0, 1)) > 1
end

--- The two sign cells as a 'statuscolumn' fragment: the highest-priority git
--- sign, then the highest-priority other sign. A double-width other sign takes
--- both cells.
---@param signs config.statuscolumn.Sign[]
function M.cells(signs)
    local git, other
    for _, s in ipairs(signs) do
        if s.git then
            git = (not git or s.priority > git.priority) and s or git
        else
            other = (not other or s.priority > other.priority) and s or other
        end
    end
    if other and wide(other) then
        return "%#SignColumn#" .. cell(other) .. "%*"
    end
    return "%#SignColumn#" .. (git and cell(git) or " ") .. (other and cell(other) or " ") .. "%*"
end

-- ns id -> is it a gitsigns sign namespace ("gitsigns_signs_" and
-- "gitsigns_signs_staged", gitsigns/signs.lua `M.new`)
local git_ns = {}

local function is_git(ns)
    if git_ns[ns] == nil then
        for name, id in pairs(vim.api.nvim_get_namespaces()) do
            git_ns[id] = vim.startswith(name, "gitsigns_signs_")
        end
        git_ns[ns] = git_ns[ns] or false -- anonymous namespace
    end
    return git_ns[ns]
end

function M.render()
    local win = vim.g.statusline_winid
    -- %l is the bare number; the native column's trailing space is ours to add
    local number = (vim.wo[win].number or vim.wo[win].relativenumber) and "%l " or ""
    if vim.wo[win].signcolumn == "no" then
        return number
    end
    local signs = {}
    if vim.v.virtnum == 0 then
        local row = vim.v.lnum - 1
        local marks = vim.api.nvim_buf_get_extmarks(
            vim.api.nvim_win_get_buf(win),
            -1,
            { row, 0 },
            { row, -1 },
            { type = "sign", details = true }
        )
        for _, mark in ipairs(marks) do
            local d = mark[4]
            if d.sign_text then
                signs[#signs + 1] =
                    { git = is_git(d.ns_id), text = d.sign_text, hl = d.sign_hl_group, priority = d.priority }
            end
        end
    end
    -- one blank cell between the signs and the number: an icon like ⚠ is one
    -- cell wide to nvim but the font draws it wider, over the first digit
    return M.cells(signs) .. (number ~= "" and " " or "") .. number
end

function M.setup()
    vim.o.statuscolumn = "%!v:lua.require'config.statuscolumn'.render()"
end

return M
