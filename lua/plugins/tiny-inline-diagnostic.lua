-- Diagnostics drawn inline at the cursor line; core/lsp.lua turns off the
-- built-in virtual_text so the two don't both draw.
return {
    "rachartier/tiny-inline-diagnostic.nvim",
    event = "LspAttach",
    priority = 1000,
    opts = {
        preset = "classic",
        options = {
            use_icons_from_diagnostic = true,
            multilines = { enabled = true },
        },
    },
}
