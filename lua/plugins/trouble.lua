return {
    "folke/trouble.nvim",
    cmd = "Trouble",
    ---@module "trouble"
    ---@type trouble.Config
    opts = {},
    keys = {
        { "<leader>ta", "<cmd>Trouble diagnostics toggle<cr>", desc = "All diagnostics" },
        { "<leader>tc", "<cmd>Trouble diagnostics toggle filter.buf=0<cr>", desc = "Current file diagnostics" },
        { "<leader>ts", "<cmd>Trouble symbols toggle focus=false<cr>", desc = "Symbols" },
        { "<leader>tl", "<cmd>Trouble lsp toggle focus=false win.position=right<cr>", desc = "LSP refs/defs" },
        {
            "]w",
            function()
                require("trouble").next({ skip_groups = true, jump = true })
            end,
            desc = "Next Trouble item",
        },
        {
            "[w",
            function()
                require("trouble").prev({ skip_groups = true, jump = true })
            end,
            desc = "Prev Trouble item",
        },
    },
}
