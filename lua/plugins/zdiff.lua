-- zdiff has no setup(): keys are buffer-local maps set on its FileType (zdiff/README.md "Keymaps").
local function session()
    local buf = vim.api.nvim_get_current_buf()
    for _, s in pairs(require("zdiff")._sessions) do
        if s.buf == buf then
            return s
        end
    end
end

-- Yank "path:3, 5-7" for the cursor line or the visual lines (zdiff's own yank_ref
-- went with the rewrite). Sources come from zdiff/session.lua `self.rendered.sources`.
local function yank_ref()
    local s = session()
    if not s then
        return
    end
    local a, b = vim.fn.line("v"), vim.fn.line(".")
    if vim.fn.mode() == "n" then
        a = b
    else
        vim.cmd("normal! \27")
    end
    local sources = {}
    for line = math.min(a, b), math.max(a, b) do
        sources[#sources + 1] = s.rendered.sources[line] or false
    end
    local ref, err = require("config.zdiff").ref(sources)
    if not ref then
        vim.notify("Cannot yank: " .. err, vim.log.levels.WARN)
        return
    end
    vim.fn.setreg('"', ref)
    vim.fn.setreg("+", ref)
    vim.notify("Yanked: " .. ref)
end

return {
    "martindur/zdiff.nvim",
    cmd = "Zdiff",
    keys = {
        { "<leader>zd", "<cmd>Zdiff<cr>", desc = "Zdiff (uncommitted)" },
        { "<leader>zD", "<cmd>Zdiff main<cr>", desc = "Zdiff (vs main)" },
    },
    init = function()
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("zdiff_keys", { clear = true }),
            pattern = "zdiff",
            callback = function(ev)
                local function map(mode, lhs, rhs, desc)
                    vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
                end
                map("n", "o", "<cmd>ZdiffOpen<cr>", "Open source line")
                map("n", "<Tab>", "<cmd>ZdiffToggle<cr>", "Toggle file")
                map("n", "R", "<cmd>ZdiffRefresh<cr>", "Refresh")
                map("n", "q", function()
                    require("mini.bufremove").delete() -- keeps the window, unlike :bdelete
                end, "Close") -- not <Space>: that is <leader>
                map({ "n", "x" }, "Y", yank_ref, "Yank file:line reference")
                -- which-key lists only this buffer's maps (which-key README, `global = false`).
                map("n", "?", function()
                    require("which-key").show({ global = false })
                end, "Show zdiff keys")
                -- ? opened the list, so listing it there says nothing.
                require("which-key").add({ "?", buffer = ev.buf, hidden = true })
            end,
        })
    end,
    config = function()
        -- Vue hunks get each SFC block highlighted in its own language (config/zdiff
        -- split_vue). zdiff/session.lua looks up `syntax.highlights` at each render.
        -- A "? keys" hint after the title. zdiff/session.lua `Session:render` replaces
        -- every line (dropping extmarks), so re-add it after each render.
        local Session = require("zdiff.session")
        local render = Session.render
        local hint = vim.api.nvim_create_namespace("zdiff_hint")
        Session.render = function(self, ...)
            local ret = render(self, ...)
            vim.api.nvim_buf_clear_namespace(self.buf, hint, 0, -1)
            vim.api.nvim_buf_set_extmark(self.buf, hint, 0, 0, {
                virt_text = { { "  press ? for keys", "Comment" } },
            })
            return ret
        end
        local syntax = require("zdiff.syntax")
        local highlights = syntax.highlights
        syntax.highlights = function(files, patch_rows)
            return highlights(require("config.zdiff").split_vue(files, patch_rows))
        end
    end,
}
