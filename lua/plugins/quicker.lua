return {
    "stevearc/quicker.nvim",
    ft = "qf",
    ---@module "quicker"
    ---@type quicker.SetupOptions
    opts = {
        -- buffer-local in the quickfix window
        keys = {
            {
                ">",
                function()
                    require("quicker").expand({ before = 2, after = 2, add_to_existing = true })
                end,
                desc = "Expand quickfix context",
            },
            {
                "<",
                function()
                    require("quicker").collapse()
                end,
                desc = "Collapse quickfix context",
            },
        },
    },
    config = function(_, opts)
        require("quicker").setup(opts)

        -- quicker reports a save as a toast, "Applied 27 changes in 3 files". Say it
        -- like :s does instead, on the command line. Each quickfix line is one source
        -- line, so changes and lines are the same count.
        local notify = vim.notify
        ---@diagnostic disable-next-line: duplicate-set-field
        vim.notify = function(msg, ...)
            local n = type(msg) == "string" and msg:match("^Applied (%d+) changes? in %d+ files?$")
            if not n then
                return notify(msg, ...)
            end
            local s = n == "1" and "" or "s"
            vim.schedule(function()
                vim.api.nvim_echo({ { ("%s substitution%s on %s line%s"):format(n, s, n, s) } }, true, {})
            end)
        end
    end,
}
