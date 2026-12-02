return {
    "stevearc/conform.nvim",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "tpope/vim-sleuth" },
    config = function()
        -- Files where a project keeps its Prettier settings. CLI flags beat them, so
        -- indent flags from the buffer are only passed when none of these exist.
        local prettier_configs = {
            ".prettierrc",
            ".prettierrc.json",
            ".prettierrc.yaml",
            ".prettierrc.yml",
            ".prettierrc.json5",
            ".prettierrc.toml",
            ".prettierrc.js",
            ".prettierrc.cjs",
            ".prettierrc.mjs",
            ".prettierrc.ts",
            "prettier.config.js",
            "prettier.config.cjs",
            "prettier.config.mjs",
            "prettier.config.ts",
        }
        local function has_prettier_config(dir)
            if vim.fs.find(prettier_configs, { path = dir, upward = true })[1] then
                return true
            end
            for _, pkg in ipairs(vim.fs.find("package.json", { path = dir, upward = true, limit = math.huge })) do
                local ok, json = pcall(vim.json.decode, table.concat(vim.fn.readfile(pkg), "\n"))
                if ok and type(json) == "table" and json.prettier ~= nil then
                    return true
                end
            end
            return false
        end

        require("conform").setup({
            formatters = {
                prettier = {
                    prepend_args = function(_, ctx)
                        if has_prettier_config(ctx.dirname) then
                            return {}
                        end
                        local sw = vim.bo[ctx.buf].shiftwidth
                        local et = vim.bo[ctx.buf].expandtab
                        local args = { "--tab-width=" .. sw }
                        if not et then
                            table.insert(args, "--use-tabs")
                        end
                        if vim.bo[ctx.buf].filetype == "markdown" then
                            table.insert(args, "--prose-wrap=always")
                        end
                        return args
                    end,
                },
            },
            formatters_by_ft = {
                javascript = { "prettier" },
                typescript = { "prettier" },
                javascriptreact = { "prettier" },
                typescriptreact = { "prettier" },
                css = { "prettier" },
                html = { "prettier" },
                json = { "prettier" },
                yaml = { "prettier" },
                markdown = { "prettier" },
                graphql = { "prettier" },
                lua = { "stylua" },
                vue = { "prettier" },
            },
            format_on_save = {
                lsp_format = "fallback",
            },
        })
    end,
}
