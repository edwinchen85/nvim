-- Small vim.ui.select float under the cursor, for short lists (code actions etc.).
-- Rows are numbered; 1-9 pick at once, <CR> picks the cursor row, q/<Esc> cancel.
-- Adapted from smnatale/dotfiles nvim/lua/plugins/select.lua.
local M = {}

-- Lists longer than this go to the fuzzy picker instead (see plugins/fff.lua).
M.max = 10

function M.select(items, opts, on_choice)
    opts = opts or {}
    local format = opts.format_item or tostring
    local prompt = opts.prompt and opts.prompt:gsub(":?%s*$", "") or nil
    local lines, width = {}, vim.fn.strdisplaywidth(prompt or "")
    for i, item in ipairs(items) do
        lines[i] = ("%d. %s"):format(i, format(item))
        width = math.max(width, vim.fn.strdisplaywidth(lines[i]))
    end

    local buf = vim.api.nvim_create_buf(false, true)
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.bo[buf].bufhidden = "wipe"
    local win = vim.api.nvim_open_win(buf, true, {
        relative = "cursor",
        row = 1,
        col = 0,
        width = math.max(math.min(width, vim.o.columns - 2), 1),
        height = math.max(math.min(#lines, M.max), 1),
        style = "minimal",
        title = prompt and (" %s "):format(prompt) or nil,
        title_pos = prompt and "left" or nil,
    })
    vim.wo[win].cursorline = true

    local done = false
    local function finish(idx)
        if done then
            return
        end
        done = true
        pcall(vim.api.nvim_win_close, win, true)
        on_choice(idx and items[idx], idx)
    end

    local function map(lhs, fn)
        vim.keymap.set("n", lhs, fn, { buffer = buf, nowait = true })
    end
    map("<CR>", function()
        finish(vim.api.nvim_win_get_cursor(win)[1])
    end)
    map("q", function()
        finish(nil)
    end)
    map("<Esc>", function()
        finish(nil)
    end)
    for i = 1, math.min(#items, 9) do
        map(tostring(i), function()
            finish(i)
        end)
    end
    vim.api.nvim_create_autocmd("WinLeave", {
        buffer = buf,
        once = true,
        callback = function()
            vim.schedule(function()
                finish(nil)
            end)
        end,
    })
end

return M
