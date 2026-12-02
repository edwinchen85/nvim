vim.api.nvim_create_autocmd("LspAttach", {
    group = vim.api.nvim_create_augroup("UserLspConfig", {}),
    callback = function(ev)
        local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = ev.buf, silent = true, desc = desc })
        end

        map("n", "gD", vim.lsp.buf.declaration, "Go to declaration")
        map("n", "gd", vim.lsp.buf.definition, "Show LSP definition")
        map("n", "gi", vim.lsp.buf.implementation, "Show LSP implementations")
        map("n", "gt", vim.lsp.buf.type_definition, "Show LSP type definitions")
        map({ "n", "v" }, "ga", vim.lsp.buf.code_action, "See available code actions")
        map("n", "gR", vim.lsp.buf.rename, "Smart rename")
        map("n", "gl", vim.diagnostic.open_float, "Show line diagnostics")
        -- nvim's own :lsp restart (_core/ex_cmd.lua); lspconfig drops its :Lsp* commands when :lsp exists
        map("n", "<leader>rs", "<cmd>lsp restart<CR>", "Restart LSP")
    end,
})

-- Horizontal padding for LSP floats (hover, signature help) and diagnostic
-- floats; other callers (pipetable's cell peek) are left alone.
--
-- There is no padding option: `open_floating_preview` only takes offset_x/y,
-- which move the window rather than pad it, and `nvim_open_win` rejects
-- multi-cell border strings ("Invalid 'border'"), so a side can be a line char
-- or a blank -- never both. render-markdown's `code.left_pad` is worse: the
-- window is sized from the raw text *before* it draws, so padding shifts
-- characters past the right edge and `wrap=false` silently eats them.
--
-- Padding the contents is what works, because open_floating_preview measures
-- them to size the window -- so the float grows instead of clipping (measured:
-- content 54 -> 56 with 1 space each side). Fence lines are left alone so
-- render-markdown still recognises the code block.
local FLOAT_PAD = (" "):rep(1)
local open_floating_preview = vim.lsp.util.open_floating_preview
-- focus_id: lsp/buf.lua and lsp/handlers.lua use the LSP method; diagnostic/_float.lua
-- uses the float's scope.
local DIAGNOSTIC_SCOPES = { line = true, cursor = true, buffer = true }
local function is_padded(opts)
    local id = opts and opts.focus_id
    return type(id) == "string" and (id:match("^textDocument/") ~= nil or DIAGNOSTIC_SCOPES[id] == true)
end
---@diagnostic disable-next-line: duplicate-set-field
vim.lsp.util.open_floating_preview = function(contents, syntax, opts, ...)
    if type(contents) == "table" and is_padded(opts) then
        local padded = {}
        for i, line in ipairs(contents) do
            padded[i] = line:match("^```") and line or (FLOAT_PAD .. line .. FLOAT_PAD)
        end
        contents = padded
    end
    return open_floating_preview(contents, syntax, opts, ...)
end

-- No `border`: open_floating_preview falls back to `vim.o.winborder`
-- (lsp/util.lua:37), set to "rounded" in config/options.lua.
local float_opts = {
    focusable = true,
    style = "minimal",
    source = true,
    scope = "line",
    header = "",
    prefix = "",
}
local severity = vim.diagnostic.severity

vim.diagnostic.config({
    float = float_opts,
    -- the built-in [d / ]d (_core/defaults.lua) read this; open the float on arrival
    jump = {
        on_jump = function(_, bufnr)
            vim.diagnostic.open_float({ bufnr = bufnr, focus = false })
        end,
    },
    signs = {
        text = {
            [severity.ERROR] = " ",
            [severity.WARN] = " ",
            [severity.INFO] = " ",
            [severity.HINT] = " ",
        },
    },
})

-- Reloading a buffer (`:e!`, or autoread when a file changes on disk) detaches
-- its LSP clients, and the reset fires DiagnosticChanged, whose built-in
-- handler (diagnostic.lua, group `nvim.diagnostic.status`) calls
-- `nvim__redraw` on the spot. That draws the window mid-reload, after
-- treesitter has detached but before it reattaches -- so markdown links flash
-- their raw `[text](url)` for a frame. Same redraw, deferred until the reload
-- is done. Mirrors the built-in (diagnostic.lua), floats skipped like there.
vim.api.nvim_create_autocmd("DiagnosticChanged", {
    group = vim.api.nvim_create_augroup("nvim.diagnostic.status", { clear = true }),
    callback = function(ev)
        vim.schedule(function()
            if vim.api.nvim_buf_is_loaded(ev.buf) and vim.fn.win_gettype(vim.fn.bufwinid(ev.buf)) == "" then
                vim.api.nvim__redraw({ buf = ev.buf, statusline = true })
            end
        end)
    end,
    desc = "diagnostics component for the statusline, redrawn after reloads",
})

-- servers are chatty at the default WARN level; the log is otherwise unbounded
vim.lsp.log.set_level(vim.log.levels.ERROR)

-- suppress irrelevant lspconfig messages
local _notify = vim.notify
vim.notify = function(msg, ...)
    -- msg is not always a string (callers pass tables/numbers), so guard before matching
    if type(msg) == "string" and msg:match("%[lspconfig%]") then
        return
    end
    return _notify(msg, ...)
end
