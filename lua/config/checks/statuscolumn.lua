-- run with: nvim -l lua/config/checks/statuscolumn.lua
vim.opt.rtp:prepend(vim.fn.stdpath("config"))
local cells = require("config.statuscolumn").cells

local function eq(got, want)
    assert(got == want, ("got %q, want %q"):format(got, want))
end

local git = { git = true, text = "▎ ", hl = "GitSignsAdd", priority = 6 }
local staged = { git = true, text = "▎ ", hl = "GitSignsStagedAdd", priority = 5 }
local err = { git = false, text = "E ", hl = "DiagnosticSignError", priority = 12 }
local warn = { git = false, text = "W ", hl = "DiagnosticSignWarn", priority = 11 }

eq(cells({}), "%#SignColumn#  %*")
eq(cells({ git }), "%#SignColumn#%#GitSignsAdd#▎%#SignColumn# %*")
eq(cells({ err }), "%#SignColumn# %#DiagnosticSignError#E%#SignColumn#%*")
-- both on one line share the column, whatever the order or priorities
eq(
    cells({ warn, staged, err, git }),
    "%#SignColumn#%#GitSignsAdd#▎%#SignColumn#%#DiagnosticSignError#E%#SignColumn#%*"
)
-- a literal % must not start a statusline item
eq(cells({ { git = false, text = "%", priority = 1 } }), "%#SignColumn# %%%#SignColumn#%*")
-- a double-width sign cannot share
eq(cells({ git, { git = false, text = "🛑", priority = 1 } }), "%#SignColumn#🛑%#SignColumn#%*")
print("statuscolumn ok")
