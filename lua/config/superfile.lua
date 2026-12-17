-- Superfile (spf) in a full-screen float. Opening a file in spf writes its path to
-- a chooser file (`--chooser-file`) and quits; we then edit that path here, so no
-- nested nvim starts inside the float.
local M = {}

function M.open()
    local chooser = vim.fn.tempname()
    local name = vim.api.nvim_buf_get_name(0)
    local dir = (name ~= "" and vim.bo.buftype == "") and vim.fs.dirname(name) or vim.fn.getcwd()
    local term = Snacks.terminal({ "spf", "--chooser-file", chooser, dir }, {
        -- We close it ourselves: snacks' auto_close (snacks/terminal.lua `M.open`) wipes
        -- the buffer inside its TermClose handler, so later handlers never run.
        auto_close = false,
        win = { width = 0, height = 0, border = "none" },
    })
    term:on("TermClose", function()
        vim.schedule(function()
            term:close()
            local ok, lines = pcall(vim.fn.readfile, chooser)
            vim.fn.delete(chooser)
            local path = ok and lines[1] or ""
            if path ~= "" then
                vim.cmd.edit(vim.fn.fnameescape(path))
            end
        end)
    end, { buf = true })
end

return M
