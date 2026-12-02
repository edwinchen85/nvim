-- All a/i textobjects live here; mini.ai replaces targets.vim.
--
-- Text objects (brackets, quotes, tags, `b`, `q`) are mini.ai's defaults, plus a
-- `,` separator to match targets.vim's `da,`/`di,`. Code shapes (f, c, a, x) read
-- the treesitter queries that nvim-treesitter-textobjects ships: that plugin stays
-- installed for its query files and its ]m/[[ jumps, but selects nothing itself, so
-- mini.ai's search (jump ahead, `an`/`il` next/last) works for every object.
-- mini.ai's own function-call object moves to `F`.
return {
    "echasnovski/mini.ai",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
        { "nvim-treesitter/nvim-treesitter-textobjects", dependencies = { "nvim-treesitter/nvim-treesitter" } },
    },
    config = function()
        local ai = require("mini.ai")
        local function ts(name)
            return ai.gen_spec.treesitter({ a = "@" .. name .. ".outer", i = "@" .. name .. ".inner" })
        end
        ai.setup({
            -- Search this many lines around the cursor; the default 50 misses the
            -- edges of a long function.
            n_lines = 500,
            custom_textobjects = {
                [","] = ai.gen_spec.pair(",", ",", { type = "non-balanced" }),
                f = ts("function"),
                c = ts("class"),
                a = ts("parameter"),
                x = ts("attribute"),
                F = ai.gen_spec.function_call(),
            },
        })

        -- Jumps between functions and classes. mini.ai has no "next function" motion.
        require("nvim-treesitter-textobjects").setup({ move = { set_jumps = true } })
        local move = require("nvim-treesitter-textobjects.move")
        for lhs, spec in pairs({
            ["]m"] = { move.goto_next_start, "@function.outer" },
            ["]]"] = { move.goto_next_start, "@class.outer" },
            ["]M"] = { move.goto_next_end, "@function.outer" },
            ["]["] = { move.goto_next_end, "@class.outer" },
            ["[m"] = { move.goto_previous_start, "@function.outer" },
            ["[["] = { move.goto_previous_start, "@class.outer" },
            ["[M"] = { move.goto_previous_end, "@function.outer" },
            ["[]"] = { move.goto_previous_end, "@class.outer" },
        }) do
            local goto_fn, obj = spec[1], spec[2]
            vim.keymap.set({ "n", "x", "o" }, lhs, function()
                goto_fn(obj, "textobjects")
            end, { desc = "Go to " .. obj })
        end
    end,
}
