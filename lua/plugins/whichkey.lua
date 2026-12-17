return {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
        plugins = {
            presets = {
                operators = false,
                motions = false,
                text_objects = false,
                nav = false,
            },
        },
        win = {
            -- The classic preset sets border = "none" (which-key/presets.lua),
            -- overriding the global winborder.
            border = "rounded",
            padding = { 2, 2 },
        },
        layout = {
            width = { min = 20, max = 50 },
            spacing = 10,
        },
        triggers = {
            { "<leader>", mode = { "n", "v" } },
            { "g", mode = { "n", "v" } },
            { "z", mode = { "n", "v" } },
            { "<C-w>", mode = "n" },
            { '"', mode = { "n", "v" } },
            { "'", mode = { "n", "v" } },
            { "`", mode = { "n", "v" } },
            { "<C-r>", mode = "i" },
        },
        spec = {
            { "<leader>a", group = "AI" },
            { "<leader>d", group = "Debug" },
            { "<leader>f", group = "Find" },
            { "<leader>n", group = "Notification" },
            { "<leader>r", group = "Window" },
            { "<leader>t", group = "Trouble" },
            { "<leader>z", group = "Zdiff" },
            { "<leader><tab>", group = "Toggle" },
        },
        disable = {
            ft = { "fugitive", "NvimTree" },
        },
    },
    keys = {
        { "<leader>h", "<cmd>nohl<cr>", desc = "No Highlight" },
        { "<leader>;", "@:", desc = "Repeat Command" },
        {
            "<leader>c",
            function()
                require("mini.bufremove").delete()
            end,
            desc = "Close Buffer",
        },
        {
            "<leader>C",
            function()
                for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                    if vim.bo[buf].buflisted then
                        require("mini.bufremove").delete(buf)
                    end
                end
            end,
            desc = "Close All Buffers",
        },
        { "<leader>e", "<cmd>NvimTreeToggle<cr>", desc = "Explorer" },
        {
            "<leader>E",
            function()
                require("config.superfile").open()
            end,
            desc = "Superfile",
        },
        { "<leader>q", "<cmd>ToggleQuickFix<cr>", desc = "Toggle Quickfix" },
        { "<leader>rw", "<cmd>RotateWindows<cr>", desc = "Rotate Windows" },
        { "<leader>v", "<cmd>vsp #<cr>", desc = "Vsplit Last" },
        { "<leader>w", "<cmd>w<cr>", desc = "Save" },
        { "<leader>W", "<cmd>noa w<cr>", desc = "Save (No Format)" },
        { "<leader><leader>", "<C-^>", desc = "Previous Buffer" },
        {
            "<leader>nh",
            function()
                require("mini.notify").show_history()
            end,
            desc = "Notification History",
        },
        { "<leader><tab>c", "<cmd>set cursorline!<cr>", desc = "Cursor Line" },
        { "<leader><tab>d", "<cmd>ToggleDiagnostics<cr>", desc = "Diagnostics" },
        { "<leader><tab>i", "<cmd>ToggleInlayHint<cr>", desc = "Inlay Hint" },
        { "<leader><tab>n", "<cmd>set relativenumber!<cr>", desc = "Relative Number" },
        { "<leader><tab>p", "<cmd>Px!<cr>", desc = "Rem to Px" },
        { "<leader><tab>r", "<cmd>Rem!<cr>", desc = "Px to Rem" },
        { "<leader><tab>s", "<cmd>ToggleSpell<cr>", desc = "Spell Check" },
        { "<leader><tab>t", "<cmd>ToggleTailwindFold<cr>", desc = "Tailwind Fold" },
        { "<leader><tab>v", "<cmd>ToggleVirtualText<cr>", desc = "Virtual Text" },
        { "<leader><tab>w", "<cmd>lua vim.wo.wrap = not vim.wo.wrap<cr>", desc = "Wrap" },
    },
}
