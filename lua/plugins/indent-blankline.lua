return {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    -- Not BufReadPre: setup() runs ibl's refresh_all (ibl/init.lua), which
    -- nvim_win_call()s every window; with a float open (a notification), that
    -- trips E201 "*ReadPre autocommands must not change current buffer".
    event = { "BufReadPost", "BufNewFile" },
    config = function()
        -- IblIndent comes from the colorscheme (tokyonight's
        -- `groups/indent-blankline.lua`); ibl's `highlights.lua` falls back to
        -- `Whitespace` for themes that skip it.
        require("ibl").setup({
            scope = {
                highlight = "IblIndent",
                show_start = false,
                show_end = false,
                show_exact_scope = false,
            },
            indent = {
                char = "▏",
                highlight = "IblIndent",
            },
            exclude = {
                filetypes = {
                    "help",
                    "json",
                    "neo-tree",
                    "snacks_dashboard",
                    "Trouble",
                },
            },
        })

        -- A block cursor redraws the cell's glyph, so a guide under it shows
        -- as a thin line inside the cursor. Overlay a blank there: ibl draws
        -- its guides as overlay virt_text at priority 1 (indent) and 1024
        -- (scope), ibl/config.lua; this one outranks both. Not in insert
        -- mode, where the bar cursor sits beside the cell, not over it.
        local ns = vim.api.nvim_create_namespace("ibl_cursor_cell")
        local function hide_under_cursor(args)
            vim.api.nvim_buf_clear_namespace(args.buf, ns, 0, -1)
            if vim.api.nvim_get_mode().mode:find("^[iR]") then
                return
            end
            local row, col = unpack(vim.api.nvim_win_get_cursor(0))
            local line = vim.api.nvim_get_current_line()
            if not line:sub(col + 1, col + 1):match("^[ \t]$") then
                return
            end
            vim.api.nvim_buf_set_extmark(args.buf, ns, row - 1, col, {
                virt_text = { { " " } },
                virt_text_pos = "overlay",
                hl_mode = "combine",
                priority = 2048,
            })
        end
        vim.api.nvim_create_autocmd({ "CursorMoved", "ModeChanged", "BufEnter" }, {
            group = vim.api.nvim_create_augroup("ibl_cursor_cell", {}),
            callback = hide_under_cursor,
        })
        vim.api.nvim_create_autocmd("WinLeave", {
            group = "ibl_cursor_cell",
            callback = function(args)
                vim.api.nvim_buf_clear_namespace(args.buf, ns, 0, -1)
            end,
        })
    end,
}
