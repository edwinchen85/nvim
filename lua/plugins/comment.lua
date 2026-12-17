local M = {
    "numToStr/Comment.nvim",
    -- <leader>/ is the only entry point; Comment's own gc/gb maps are off (see
    -- setup), which leaves nvim's built-in gc/gcc in place.
    keys = {
        { "<leader>/", "<Plug>(comment_toggle_linewise_current)", desc = "Comment", remap = true },
        { "<leader>/", "<Plug>(comment_toggle_linewise_visual)", mode = "x", desc = "Comment", remap = true },
    },
    dependencies = {
        {
            "JoosepAlviste/nvim-ts-context-commentstring",
            event = "VeryLazy",
        },
    },
}

function M.config()
    vim.g.skip_ts_context_commentstring_module = true
    ---@diagnostic disable: missing-fields
    require("ts_context_commentstring").setup({
        enable_autocmd = false,
    })

    local ts_pre_hook = require("ts_context_commentstring.integrations.comment_nvim").create_pre_hook()
    require("Comment").setup({
        pre_hook = function(ctx)
            return ts_pre_hook(ctx) or vim.bo.commentstring
        end,
        mappings = { basic = false, extra = false },
    })
end

return M
