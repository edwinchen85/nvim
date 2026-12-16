-- Pure check for config/inline_select: digit, <CR>, <Esc> and leaving the window.
--
--   nvim -l lua/config/checks/inline_select.lua

local s = require("config.inline_select")
local items = { "a", "b", "c" }
local origin = vim.api.nvim_get_current_win()

local function run(keys)
    local got = { called = false }
    s.select(items, { prompt = "Pick:" }, function(item, idx)
        got.called, got.item, got.idx = true, item, idx
    end)
    local win = vim.api.nvim_get_current_win()
    local cfg = vim.api.nvim_win_get_config(win)
    assert(cfg.relative == "win" or cfg.relative == "cursor", "float opened")
    if keys then
        vim.api.nvim_feedkeys(vim.keycode(keys), "x", false)
    end
    return got, win
end

local got = run("2")
assert(got.called and got.item == "b" and got.idx == 2, "digit picks")

got = run("j<CR>")
assert(got.item == "b" and got.idx == 2, "<CR> picks cursor row")

got = run("<Esc>")
assert(got.called and got.item == nil and got.idx == nil, "<Esc> cancels")

local win
got, win = run()
assert(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)[1] == "1. a", "rows numbered")
vim.api.nvim_set_current_win(origin)
vim.wait(100, function()
    return got.called
end)
assert(got.called and got.item == nil, "leaving cancels")
assert(not vim.api.nvim_win_is_valid(win), "float closed")

print("inline_select: ok")
