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
    end,
}
