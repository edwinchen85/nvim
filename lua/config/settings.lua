local api = vim.api
-- disable modifyOtherKeys after nvim terminal init (fixes Cmd+V paste in Ghostty+tmux)
-- restore is handled by shell wrapper in ~/.zshrc after nvim exits
vim.api.nvim_create_autocmd({ "VimEnter" }, {
    callback = function()
        io.write("\027[>4;0m")
        io.flush()
    end,
})

-- override for all file types
vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
    callback = function()
        vim.cmd("set formatoptions-=cro")
    end,
})

---@diagnostic disable-next-line: param-type-mismatch
vim.api.nvim_create_autocmd({ "CmdWinEnter" }, {
    callback = function()
        vim.cmd("quit")
    end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter" }, {
    pattern = { "*" },
    callback = function()
        vim.cmd("checktime")
    end,
})

-- 'autoread' skips a file created after its buffer opened (W13 warns, no
-- FileChangedShell fires), so the buffer stays blank. Reload such a buffer
-- when it is untouched and empty but its file now has content.
local function reload_if_created(buf)
    local name = vim.api.nvim_buf_get_name(buf)
    if
        name ~= ""
        and vim.bo[buf].buftype == ""
        -- snacks shows images in an empty buffer of its own: re-editing it re-runs
        -- its BufReadCmd and leaves the image stuck on "identify loading …"
        and vim.bo[buf].filetype ~= "image"
        and not vim.bo[buf].modified
        and vim.api.nvim_buf_line_count(buf) == 1
        and vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] == ""
        and vim.fn.getfsize(name) > 0
    then
        vim.api.nvim_buf_call(buf, function()
            vim.cmd("silent! edit")
        end)
    end
end

vim.api.nvim_create_autocmd({ "BufWinEnter", "FocusGained" }, {
    callback = function()
        for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
            reload_if_created(vim.api.nvim_win_get_buf(win))
        end
    end,
})

-- the empty [No Name] buffer nvim opens with (shown as "[Scratch]" in snacks'
-- buffer picker) outlives its usefulness once a real buffer exists; wipe it
-- rather than let it clutter the buffer list forever. Deleting it while it's
-- still the buffer on screen would close the last window (E444), so this only
-- ever touches copies that aren't displayed anywhere.
local function wipe_stale_scratch(keep)
    -- `:mksession` output (nvim 0.12's `:restart`, session managers) sets
    -- SessionLoad while it runs and wipes the startup buffer itself on the last
    -- lines; wiping it first makes that trailing `bwipe` fail with E517.
    if vim.g.SessionLoad ~= nil then
        return
    end
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
        -- no line-count/content check: a buffer that's fallen out of every
        -- window unloads, and an unloaded buffer reports 0 lines regardless
        -- of what it held -- unnamed + normal buftype + unmodified is already
        -- specific enough (real unsaved scratch text would be "modified")
        if
            buf ~= keep
            and vim.api.nvim_buf_is_loaded(buf)
            and vim.bo[buf].buftype == ""
            and vim.api.nvim_buf_get_name(buf) == ""
            and not vim.bo[buf].modified
            and #vim.fn.win_findbuf(buf) == 0
        then
            vim.api.nvim_buf_delete(buf, {})
        end
    end
end

vim.api.nvim_create_autocmd("BufAdd", {
    callback = function(args)
        -- deferred: the new buffer hasn't landed in its window yet at BufAdd
        -- time, so the old empty buffer may still be on screen right now
        vim.schedule(function()
            wipe_stale_scratch(args.buf)
        end)
    end,
})

-- catches the case BufAdd's defer missed: the empty buffer was still on
-- screen a tick later too, and only freed up once the window actually
-- switched onto the new buffer
vim.api.nvim_create_autocmd("BufEnter", {
    callback = function(args)
        wipe_stale_scratch(args.buf)
    end,
})

-- `:restart` sources its session from inside UIEnter, where nvim doesn't reset
-- did_filetype() between buffers. When the first buffer read lazy-loads
-- mason-lspconfig, vim.lsp.enable() runs `doautoall FileType`, which flips that
-- flag, so filetypedetect's `setf` is skipped and the buffer comes back with no
-- filetype (no treesitter). Setting 'filetype' directly isn't gated by the flag.
vim.api.nvim_create_autocmd("SessionLoadPost", {
    group = vim.api.nvim_create_augroup("session_redetect_filetype", { clear = true }),
    callback = function()
        for _, buf in ipairs(api.nvim_list_bufs()) do
            if
                api.nvim_buf_is_loaded(buf)
                and vim.bo[buf].buftype == ""
                and vim.bo[buf].filetype == ""
                and api.nvim_buf_get_name(buf) ~= ""
            then
                local ft, on_detect = vim.filetype.match({ buf = buf })
                if ft then
                    if on_detect then
                        on_detect(buf)
                    end
                    vim.bo[buf].filetype = ft
                end
            end
        end
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("vertical_help", { clear = true }),
    pattern = "help",
    callback = function()
        vim.bo.bufhidden = "unload"
        vim.cmd.wincmd("L")
        vim.cmd.wincmd("=")
    end,
})

-- display brief highlight upon yank
api.nvim_create_autocmd("TextYankPost", {
    callback = function()
        vim.hl.hl_op({ higroup = "IncSearch", timeout = 100 })
    end,
})

-- start hlslens immediately after a `/` or `?` search (not just on n/N)
vim.api.nvim_create_autocmd("CmdlineLeave", {
    group = vim.api.nvim_create_augroup("hlslens_search", { clear = true }),
    callback = function()
        if vim.v.event.abort then
            return
        end
        local ct = vim.fn.getcmdtype()
        if ct == "/" or ct == "?" then
            vim.schedule(function()
                pcall(function()
                    require("hlslens").start()
                end)
            end)
        end
    end,
})

-- vimdows to close with 'q'
vim.cmd([[autocmd FileType help,lspinfo,man,qf,netrw,tsplayground nnoremap <buffer><silent> q :close<CR>]])

-- wrap and spell for commit messages
vim.api.nvim_create_autocmd({ "CursorHold" }, {
    callback = function()
        local status_ok, luasnip = pcall(require, "luasnip")
        if not status_ok then
            return
        end
        if luasnip.expand_or_jumpable() then
            -- ask maintainer for option to make this silent
            -- luasnip.unlink_current()
            vim.cmd([[silent! lua require("luasnip").unlink_current()]])
        end
    end,
})

-- treesitter powered fold
-- local parsers = require("nvim-treesitter.parsers")
-- local configs = parsers.get_parser_configs()
-- local ft_str = table.concat(
--     vim.tbl_map(function(ft)
--         return configs[ft].filetype or ft
--     end, parsers.available_parsers()),
--     ","
-- )
-- vim.cmd("autocmd Filetype " .. ft_str .. " setlocal foldmethod=expr foldexpr=nvim_treesitter#foldexpr()")

-- define custom Browse command to use GBrowse with range
vim.cmd([[ command! -bar -nargs=1 Browse silent! exe '!open' shellescape(<q-args>, 1) ]])

-- rotate windows
vim.api.nvim_create_user_command("RotateWindows", function()
    local ignored_filetypes = { "neo-tree", "fidget", "Outline", "toggleterm", "qf", "notify" }
    local window_numbers = vim.api.nvim_tabpage_list_wins(0)
    local windows_to_rotate = {}

    for _, window_number in ipairs(window_numbers) do
        local buffer_number = vim.api.nvim_win_get_buf(window_number)
        local filetype = vim.bo[buffer_number].filetype

        if not vim.tbl_contains(ignored_filetypes, filetype) then
            table.insert(windows_to_rotate, { window_number = window_number, buffer_number = buffer_number })
        end
    end

    local num_eligible_windows = vim.tbl_count(windows_to_rotate)

    if num_eligible_windows == 0 then
        return
    elseif num_eligible_windows == 1 then
        vim.notify("There is no other window to rotate with.", vim.log.levels.ERROR)
        return
    elseif num_eligible_windows == 2 then
        local firstWindow = windows_to_rotate[1]
        local secondWindow = windows_to_rotate[2]

        vim.api.nvim_win_set_buf(firstWindow.window_number, secondWindow.buffer_number)
        vim.api.nvim_win_set_buf(secondWindow.window_number, firstWindow.buffer_number)
    else
        vim.notify("You can only swap 2 open windows. Found " .. num_eligible_windows .. ".", vim.log.levels.ERROR)
    end
end, {})

-- resize windows
vim.api.nvim_create_autocmd("VimResized", {
    group = vim.api.nvim_create_augroup("WinResize", { clear = true }),
    command = "tabdo wincmd =",
    desc = "Auto-resize windows on terminal resize.",
})

-- toggle diagnostics
vim.api.nvim_create_user_command("ToggleDiagnostics", function()
    if vim.g.diagnostics_enabled == nil then
        vim.g.diagnostics_enabled = false
        vim.diagnostic.enable(false)
    elseif vim.g.diagnostics_enabled then
        vim.g.diagnostics_enabled = false
        vim.diagnostic.enable(false)
    else
        vim.g.diagnostics_enabled = true
        vim.diagnostic.enable()
    end
end, {})

-- lsp progress
vim.api.nvim_create_autocmd("LspProgress", {
    callback = function(ev)
        local spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" }
        vim.notify(vim.lsp.status(), vim.log.levels.INFO, {
            id = "lsp_progress",
            title = "LSP Progress",
            opts = function(notif)
                notif.icon = ev.data.params.value.kind == "end" and " "
                    or spinner[math.floor(vim.uv.hrtime() / (1e6 * 80)) % #spinner + 1]
            end,
        })
    end,
})

-- refresh lualine when quickfix list changes
local function refresh_lualine()
    vim.schedule(function()
        local ok, lualine = pcall(require, "lualine")
        if ok then
            lualine.refresh()
        end
    end)
end

-- standard quickfix commands (:grep, :make, etc.)
vim.api.nvim_create_autocmd({ "QuickFixCmdPost", "BufWinEnter", "BufWinLeave" }, {
    callback = refresh_lualine,
})

-- quicker.nvim: clears modified flag AFTER setqflist() — fire when saved
vim.api.nvim_create_autocmd("OptionSet", {
    pattern = "modified",
    callback = function(ev)
        if vim.bo[ev.buf].buftype == "quickfix" and not vim.bo[ev.buf].modified then
            refresh_lualine()
        end
    end,
})

-- auto create missing parent directories when saving a file.
vim.api.nvim_create_autocmd("BufWritePre", {
    callback = function()
        vim.fn.mkdir(vim.fn.expand("%:p:h"), "p")
    end,
})

-- Fugitive status buffer behaviours, missing-final-newline marks, marker-free hunk yanks.
require("config.fugitive").setup()
require("config.noeol").setup()
require("config.hunk_yank").setup()
require("config.statuscolumn").setup()

-- auto capitalize in markdown file
-- vim.api.nvim_create_autocmd("InsertCharPre", {
--     pattern = "*.md",
--     callback = function()
--         local pos = vim.fn.search([[\v(%^|[.!?]\_s+|\_^\-\s|\_^title\:\s|\n\n)%#]], "bcnw")
--         if pos ~= 0 then
--             vim.v.char = vim.fn.toupper(vim.v.char)
--         end
--     end,
-- })

-- vim.api.nvim_create_autocmd("FileType", {
--     pattern = "markdown",
--     callback = function()
--         vim.cmd("iabbrev i'm I'm")
--         vim.cmd("iabbrev i'll I'll")
--         vim.cmd("iabbrev i've I've")
--         vim.cmd("iabbrev i'd I'd")
--     end,
-- })
