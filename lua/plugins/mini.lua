return {
    -- Icons
    {
        "echasnovski/mini.icons",
        lazy = true,
        version = false,
        opts = {},
        init = function()
            package.preload["nvim-web-devicons"] = function()
                require("mini.icons").mock_nvim_web_devicons()
                return package.loaded["nvim-web-devicons"]
            end
        end,
    },
    -- Notifications: vim.notify toasts, history, LSP progress
    {
        "echasnovski/mini.notify",
        lazy = false, -- vim.notify must be replaced before core.lsp and quicker wrap it
        priority = 1000,
        version = false,
        config = function()
            local notify = require("mini.notify")
            notify.setup({ lsp_progress = { enable = true } })
            vim.notify = notify.make_notify()
        end,
    },
    -- Close buffers, keep window layout
    { "echasnovski/mini.bufremove", lazy = true, version = false, opts = {} },
    -- Split & join
    {
        "echasnovski/mini.splitjoin",
        keys = { "gJ", "gS" },
        config = function()
            local miniSplitJoin = require("mini.splitjoin")
            miniSplitJoin.setup({
                mappings = { toggle = "" }, -- Disable default mapping
            })
            vim.keymap.set({ "n", "x" }, "gJ", function()
                miniSplitJoin.join()
            end, { desc = "Join arguments" })
            vim.keymap.set({ "n", "x" }, "gS", function()
                miniSplitJoin.split()
            end, { desc = "Split arguments" })
        end,
    },
}
