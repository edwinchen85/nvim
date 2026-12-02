return {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
        local npairs = require("nvim-autopairs")
        local Rule = require("nvim-autopairs.rule")

        npairs.setup({
            check_ts = true,
            disable_filetype = { "snacks_picker_input", "vue" },
        })

        -- Space inside an empty pair pads both sides: ( | ) ; the closer then jumps over " )"
        npairs.add_rules({
            Rule(" ", " "):with_pair(function(opts)
                local pair = opts.line:sub(opts.col - 1, opts.col)
                return vim.tbl_contains({ "()", "[]", "{}" }, pair)
            end),
        })
        for _, close in ipairs({ ")", "}", "]" }) do
            local open = ({ [")"] = "(", ["}"] = "{", ["]"] = "[" })[close]
            npairs.add_rules({
                Rule(open .. " ", " " .. close)
                    :with_pair(function()
                        return false
                    end)
                    :with_move(function(opts)
                        return opts.prev_char:match(".%" .. close) ~= nil
                    end)
                    :use_key(close),
            })
        end
    end,
}
