-- snacks.image renders ```mermaid blocks with `mmdc`, whose puppeteer wants its
-- own Chrome download; npm's allow-scripts blocks that, so point it at the
-- installed Chrome instead. An explicit env var still wins.
local chrome = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
if not vim.env.PUPPETEER_EXECUTABLE_PATH and vim.uv.fs_stat(chrome) then
    vim.env.PUPPETEER_EXECUTABLE_PATH = chrome
end

return {
    "folke/snacks.nvim",
    priority = 1000,
    lazy = false,
    opts = {
        -- Full screen: snacks/win.lua treats a 0 width/height as the whole editor.
        lazygit = { win = { width = 0, height = 0, border = "none" } },
        -- Animate <C-d>/<C-u>, gg/G and mouse scrolls, like VS Code.
        scroll = { enabled = true },
        image = {
            force = true, -- try displaying the image, even if the terminal does not support it
            doc = {
                inline = false, -- only show an image in a float on hover
                max_width = 60,
                max_height = 30,
            },
        },
    },
    config = function(_, opts)
        -- Image previews only in prose files. snacks attaches to every language with a
        -- queries/<lang>/images.scm (snacks/image/init.lua `M.langs`), which includes
        -- html, css, js/tsx, vue and svelte: an `<img src>` under the cursor there opens a float.
        local docs = { markdown = true, markdown_inline = true, norg = true, latex = true, typst = true }
        local image = require("snacks.image")
        local langs = image.langs
        image.langs = function(...)
            return vim.tbl_filter(function(lang)
                return docs[lang]
            end, langs(...))
        end
        -- Herdr reports the pane's rows/cols but 0 pixels (TIOCGWINSZ xpixel/ypixel), and
        -- snacks only falls back to its 9x18 guess when rows/cols are 0. A 0-pixel cell
        -- makes every image `nan` cells wide, so nothing is drawn: use the guess then too.
        local terminal = require("snacks.image.terminal")
        local size = terminal.size
        terminal.size = function()
            local s = size()
            if s.cell_width > 0 and s.cell_height > 0 then
                return s
            end
            local dw, dh = 9, 18 -- snacks' own fallback cell size
            return {
                width = s.columns * dw,
                height = s.rows * dh,
                columns = s.columns,
                rows = s.rows,
                cell_width = dw,
                cell_height = dh,
                scale = dw / 8,
            }
        end
        -- Under Herdr, send the image bytes (kitty `t=d`, snacks' remote path) instead of
        -- a file path for the terminal to read (`t=f`), which Herdr doesn't display.
        if vim.env.HC_TERMINAL_ID then
            local env = terminal.env
            terminal.env = function()
                local e = env()
                e.remote = true
                return e
            end
        end
        -- An image buffer's placement hides itself when the buffer leaves its last window,
        -- but snacks only un-hides inline (doc) images: back in a window, the image stays
        -- blank and the stale "identify loading …" spinner text shows through. Un-hide it
        -- once a window shows it again. (Placement.new captures `update`, so patch first.)
        local placement = require("snacks.image.placement")
        local update = placement.update
        placement.update = function(self)
            if self.hidden and not self.opts.inline and #self:wins() > 0 then
                self.hidden = false
            end
            return update(self)
        end
        -- An image buffer's progress() clears its lines while loading, which marks the
        -- buffer modified, so closing it asks to save. Clear the flag after.
        local progress = placement.progress
        placement.progress = function(self)
            progress(self)
            if vim.api.nvim_buf_is_valid(self.buf) then
                vim.bo[self.buf].modified = false
            end
        end
        require("snacks").setup(opts)
        -- An image buffer that is unloaded and later reloaded while events are off
        -- ('eventignore', as some plugins set it) skips snacks' BufReadCmd, so the raw
        -- PNG bytes land in the buffer as text under the image. Clear them and attach
        -- the image again once the buffer is back in a window.
        vim.api.nvim_create_autocmd("BufWinEnter", {
            group = vim.api.nvim_create_augroup("snacks_image_raw", { clear = true }),
            callback = function(ev)
                local buf = ev.buf
                if vim.bo[buf].filetype ~= "image" then
                    return
                end
                local lines = vim.api.nvim_buf_get_lines(buf, 0, 2, false)
                if #lines < 2 and (lines[1] or "") == "" then
                    return
                end
                vim.bo[buf].modifiable = true
                vim.api.nvim_buf_set_lines(buf, 0, -1, false, {})
                vim.bo[buf].modifiable = false
                vim.bo[buf].modified = false
                require("snacks.image.buf").attach(buf)
            end,
        })
    end,
}
