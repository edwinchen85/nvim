-- Servers to install AND enable. mason-lspconfig otherwise enables every
-- installed server, so leftovers from `:Mason` would attach too.
local servers = {
    "ts_ls",
    "vtsls",
    "html",
    "cssls",
    "jsonls",
    "tailwindcss",
    "svelte",
    "lua_ls",
    "graphql",
    "emmet_language_server",
    "prismals",
    "pyright",
    "eslint",
    "gopls",
    "vue_ls",
}

return {
    {
        "mason-org/mason-lspconfig.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            ensure_installed = servers,
            automatic_enable = servers,
        },
        dependencies = {
            {
                "mason-org/mason.nvim",
                opts = {
                    ui = {
                        icons = {
                            package_installed = "✓",
                            package_pending = "➜",
                            package_uninstalled = "✗",
                        },
                    },
                },
            },
            "neovim/nvim-lspconfig",
        },
    },
    {
        "WhoIsSethDaniel/mason-tool-installer.nvim",
        event = { "BufReadPre", "BufNewFile" },
        opts = {
            ensure_installed = {
                "prettier",
                "stylua",
                -- nvim-dap: JS / TS / Chrome (lua/plugins/dap.lua)
                "js-debug-adapter",
                -- nvim-dap-go (already installed; listed so a fresh machine gets it)
                "delve",
            },
        },
        dependencies = {
            "mason-org/mason.nvim",
        },
    },
}
