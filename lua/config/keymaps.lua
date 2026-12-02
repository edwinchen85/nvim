local u = require("config.utils")

-- Prevent tab map to override control i
u.nmap("<C-i>", "<C-i>", { noremap = true, silent = true })

-- Vertical Traversal
u.nmap("<Down>", "gj")
u.nmap("<Up>", "gk")

-- Traverse start and end of line
u.map({ "n", "o", "x" }, "H", "^")
u.map({ "n", "o", "x" }, "L", "g_")

-- Automatically add jumps > 1 to jump list
u.nmap("k", [[(v:count > 1 ? "m'" . v:count : '') . 'gk'"]], { expr = true })
u.nmap("j", [[(v:count > 1 ? "m'" . v:count : '') . 'gj'"]], { expr = true })

-- Tab to jump to match
u.map({ "n", "x", "o" }, "<Tab>", "%", { remap = true })

-- Terminal
u.tmap("<C-o>", "<C-\\><C-n>")

-- Maximizer
u.nmap("<C-w>m", ":MaximizerToggle!<cr>")

-- Better join
u.nmap("J", "mzJ`z")

-- Better indenting
u.xmap("<", "<gv")
u.xmap(">", ">gv")

-- Window navigation
local function nav(wincmd)
    local cur = vim.api.nvim_get_current_win()
    local prev = vim.fn.win_getid(vim.fn.winnr("#"))
    vim.cmd("wincmd " .. wincmd)
    -- Going up/down from a full-width split (toggleterm) picks the window over
    -- the cursor's column, often the side tree. Prefer the last-used window,
    -- else the one right of the tree.
    if (wincmd == "j" or wincmd == "k") and vim.bo.filetype == "NvimTree" then
        local tree = vim.api.nvim_get_current_win()
        local function rows(win)
            local top = vim.api.nvim_win_get_position(win)[1]
            return top, top + vim.api.nvim_win_get_height(win)
        end
        local ok_prev = prev ~= 0 and prev ~= cur and prev ~= tree and vim.api.nvim_win_get_config(prev).relative == ""
        if ok_prev then
            local cur_top, cur_bot = rows(cur)
            local prev_top, prev_bot = rows(prev)
            ok_prev = wincmd == "k" and prev_bot <= cur_top or wincmd == "j" and prev_top >= cur_bot
        end
        if ok_prev then
            vim.api.nvim_set_current_win(prev)
        else
            vim.cmd("wincmd l")
        end
    end
end

vim.keymap.set("n", "<C-h>", function()
    nav("h")
end, { desc = "Nav left" })
vim.keymap.set("n", "<C-j>", function()
    nav("j")
end, { desc = "Nav down" })
vim.keymap.set("n", "<C-k>", function()
    nav("k")
end, { desc = "Nav up" })
-- In toggleterm, up/down only: the shell takes <C-j> as Enter and <C-k> is
-- unused, while <C-h>/<C-l> stay the shell's (backspace, clear screen).
vim.api.nvim_create_autocmd("FileType", {
    pattern = "toggleterm",
    callback = function(ev)
        vim.keymap.set("t", "<C-j>", function()
            nav("j")
        end, { buffer = ev.buf, desc = "Nav down" })
        vim.keymap.set("t", "<C-k>", function()
            nav("k")
        end, { buffer = ev.buf, desc = "Nav up" })
    end,
})
vim.keymap.set("n", "<C-l>", function()
    nav("l")
end, { desc = "Nav right" })

-- Page up down and center
for _, d in ipairs({ "f", "b", "u", "d" }) do
    u.nmap("<C-" .. d .. ">", "<C-" .. d .. ">zz")
end

-- Close window
u.nmap("<C-c>", "<C-w>c")

-- Move selected line / block of text
u.xmap("<m-j>", ":m '>+1<CR>gv=gv")
u.xmap("<m-k>", ":m '<-2<CR>gv=gv")
u.nmap("<m-j>", ":m .+1<CR>==")
u.nmap("<m-k>", ":m .-2<CR>==")

-- Resize window
u.nmap("<C-Down>", ":resize +2<CR>")
u.nmap("<C-Up>", ":resize -2<CR>")
u.nmap("<C-Left>", ":vertical resize +2<CR>")
u.nmap("<C-Right>", ":vertical resize -2<CR>")

-- Insert clipboard content without messing up indentation
u.imap("<C-v>", "<C-r><C-p>*")

-- Forward delete line
u.imap("<C-k>", "<C-o>D")

-- Centering only
u.nmap("G", "Gzz")

-- Retrace previous movement in files
u.nmap("``", "``zzzv")
-- Jump to last modification line
u.nmap("'.", "'.zzzv")
-- Jump to exact spot in last modification line
u.nmap("`.", "`.zzzv")

-- Sent to black hole register
u.nmap("cc", '"_cc')
u.nmap("cl", '"_cl')
u.nmap("c", '"_c')
u.xmap("c", '"_c')
u.nmap("C", '"_C')

-- Search for visually selected text
u.xmap("/", "y/\\V<C-r>=escape(@\",'/\\')<CR><CR>N", { remap = true })

-- Place cursor at the end of yank in visual mode
u.xmap("y", "ygv<ESC>")

-- Use . in visual mode to execute the dot command on each selected line
u.xmap(".", ":normal .<CR>")

-- Delete, yank last argument in comma separated list
u.nmap("dge", "EdgE")
u.nmap("yge", "EygE")

-- Avoid unintentional switches to Ex mode
u.nmap("Q", ":Wwipeall<CR>")

-- Can use <space> or <cr> to terminate wildmenu
u.cmap("<Space>", [[wildmenumode() ? '<C-y>' : '<Space>']], { expr = true, silent = false })
u.cmap("<CR>", [[wildmenumode() ? '<C-y>' : '<CR>']], { expr = true, silent = false })

-- Can use <Esc> to cancel wildmenu selection
u.cmap("<Esc>", [[wildmenumode() ? '<C-e>' : '<C-c>']], { expr = true, silent = false })

-- Can use <C-j> and <C-k> to move up and down in wild menu
u.cmap("<C-j>", [[wildmenumode() ? '<Right>' : '<Down>']], { expr = true, silent = false })
u.cmap("<C-k>", [[wildmenumode() ? '<Left>' : '<Up>']], { expr = true, silent = false })

-- EOL semicolon
u.nmap("<C-;>", "m`A;<Esc>``")
u.imap("<C-;>", "<Esc>A;<Esc>")

-- Select pasted text in visual mode
u.nmap("gp", "'`[' . strpart(getregtype(), 0, 1) . '`]'", { expr = true })

-- Paste and indent
u.nmap("p", "pm`V`]=<Esc>``")
u.nmap("P", "Pm`V`]=<Esc>``")

-- Paste and indent without overriding current register
u.xmap("p", "pgvygp=<Esc>", { remap = true })
u.xmap("P", "Pgvygp=<Esc>", { remap = true })

-- is.vim + Asterisk
u.nmap("n", "<Plug>(is-nohl)nzz<Cmd>lua require('hlslens').start()<CR>", { remap = false })
u.nmap("N", "<Plug>(is-nohl)Nzz<Cmd>lua require('hlslens').start()<CR>", { remap = false })
u.nmap("*", "<Plug>(asterisk-z*)<Plug>(is-nohl-1)<Cmd>lua require('hlslens').start()<CR>", { remap = true })
u.nmap("g*", "<Plug>(asterisk-gz*)<Plug>(is-nohl-1)<Cmd>lua require('hlslens').start()<CR>", { remap = true })
u.nmap("#", "<Plug>(asterisk-z#)<Plug>(is-nohl-1)<Cmd>lua require('hlslens').start()<CR>", { remap = true })
u.nmap("g#", "<Plug>(asterisk-gz#)<Plug>(is-nohl-1)<Cmd>lua require('hlslens').start()<CR>", { remap = true })

-- Undo break points
for _, char in ipairs({ ",", ".", "!", "?", ";", ":" }) do
    u.imap(char, char .. "<C-g>u")
end

-- Shortcut to command mode
u.nmap(";", ":", { silent = false })
u.xmap(";", ":", { silent = false })

-- Shortcut to bang
u.nmap("!", ":!", { silent = false })

-- Exclude {, }, ( and ) in jump list
for _, m in ipairs({ "}", "{", ")", "(" }) do
    u.nmap(m, ":<C-u>execute 'keepjumps normal!' v:count1 . '" .. m .. "zz'<CR>")
end

-- Column increment / decrement
u.xmap("g+", "g<C-a>", { remap = true })
u.xmap("g-", "g<C-x>", { remap = true })

-- Notification history (Snacks notifier)
u.nmap("<leader>nh", "<cmd>lua Snacks.notifier.show_history()<cr>")

-- Open current file in Finder
local function open_in_file_manager()
    local file_path = vim.fn.expand("%:p")
    if file_path ~= "" then
        vim.fn.system("open -R " .. vim.fn.shellescape(file_path))
    else
        vim.notify("No file is currently open", vim.log.levels.WARN)
    end
end

vim.keymap.set("n", "<M-o>", open_in_file_manager, { desc = "Open file" })

-- Restore vim-unimpaired conflict marker navigation in visual mode
-- nvim 0.12 defaults.lua overwrites [n/]n in xmode with treesitter node select
u.xmap("[n", "<Plug>(unimpaired-context-previous)", { remap = true })
u.xmap("]n", "<Plug>(unimpaired-context-next)", { remap = true })

-- Merge conflict resolution keybindings. The optional `|||||||` group drops a
-- diff3/zdiff3 base section along with whichever side is discarded.
local BASE = "\\%(|||||||.*\\n\\_.\\{-}\\)\\?"
require("which-key").add({ { "<leader>x", group = "Conflict" } })

vim.keymap.set("n", "<leader>xo", function()
    vim.cmd("%s/^<<<<<<<.*\\n\\(\\_.\\{-}\\)" .. BASE .. "=======.*\\n\\_.\\{-}>>>>>>>.*\\n/\\1/e")
    vim.cmd("nohlsearch")
end, { desc = "Accept ours (current branch)" })

vim.keymap.set("n", "<leader>xt", function()
    vim.cmd("%s/^<<<<<<<.*\\n\\_.\\{-}" .. BASE .. "=======.*\\n\\(\\_.\\{-}\\)>>>>>>>.*\\n/\\1/e")
    vim.cmd("nohlsearch")
end, { desc = "Accept theirs (incoming branch)" })

vim.keymap.set("n", "<leader>xb", function()
    vim.cmd("%s/^<<<<<<<.*\\n\\(\\_.\\{-}\\)" .. BASE .. "=======.*\\n\\(\\_.\\{-}\\)>>>>>>>.*\\n/\\1\\2/e")
    vim.cmd("nohlsearch")
end, { desc = "Accept both" })

-- Git group. Defined here (not in gitsigns config) so maps exist at startup;
-- gitsigns is lazy and each hunk action lazy-loads it via require on first use.
require("which-key").add({
    { "<leader>g", group = "Git" },
    { "<leader>gg", "<cmd>Gedit :<cr>", desc = "Fugitive" },
    {
        "<leader>gi",
        function()
            require("gitsigns").preview_hunk_inline()
        end,
        desc = "Preview Hunk Inline",
    },
    {
        "<leader>gj",
        function()
            require("gitsigns").next_hunk()
        end,
        desc = "Next Hunk",
    },
    {
        "<leader>gk",
        function()
            require("gitsigns").prev_hunk()
        end,
        desc = "Prev Hunk",
    },
    {
        "<leader>gp",
        function()
            require("gitsigns").preview_hunk()
        end,
        desc = "Preview Hunk",
    },
    {
        "<leader>gr",
        function()
            require("gitsigns").reset_hunk()
        end,
        desc = "Reset Hunk",
    },
    {
        "<leader>gR",
        function()
            require("gitsigns").reset_buffer()
        end,
        desc = "Reset Buffer",
    },
    {
        "<leader>gs",
        function()
            require("gitsigns").stage_hunk()
        end,
        desc = "Stage Hunk",
    },
    {
        "<leader>gS",
        function()
            require("gitsigns").stage_buffer()
        end,
        desc = "Stage Buffer",
    },
    {
        "<leader>gu",
        function()
            require("gitsigns").undo_stage_hunk()
        end,
        desc = "Undo Last Stage Hunk",
    },
    {
        "<leader>go",
        function()
            require("fff_plus").git_status()
        end,
        desc = "Open Changed File",
    },
    { "<leader>gd", "<cmd>:Gdiff!<cr>", desc = "Git Diff" },
    { "<leader>gD", "<cmd>Gtabedit @:% | Gdiff :<cr>", desc = "Git Diff Staged" },
    { "<leader>gh", "<cmd>diffget //2<cr>", desc = "Diffget Target Branch" },
    { "<leader>gl", "<cmd>diffget //3<cr>", desc = "Diffget Merge Branch" },
    { "<leader>gv", "<cmd>GV<cr>", desc = "Git Commit Browser" },
    { "<leader>gx", "<cmd>Gitsigns toggle_deleted<cr>", desc = "Toggle deleted" },
})

-- Copy a file:line reference to the system clipboard, for pasting into an
-- agent running OUTSIDE neovim (e.g. a herdr pane).
local function copy_agent_ref(opts)
    -- "%:." is the current file, relative to cwd
    local ref = vim.fn.expand("%:.")
    if opts.visual then
        -- '< and '> are only set after leaving visual mode, so read the
        -- live selection: "v" is the anchor, "." is where the cursor is now
        local s, e = vim.fn.line("v"), vim.fn.line(".")
        if s > e then
            s, e = e, s
        end
        ref = ref .. ":" .. s .. ":" .. e
        vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<Esc>", true, false, true), "nx", false)
    end
    if opts.prompt then
        local note = vim.fn.input("Prompt (optional): ")
        if note ~= "" then
            ref = ref .. " " .. note
        end
    else
        -- trailing space so the paste is ready to type after
        ref = ref .. " "
    end
    vim.fn.setreg("+", ref)
    vim.notify("Copied: " .. ref)
end
for _, m in ipairs({
    { "<leader>ay", false, "Yank file ref for agent" },
    { "<leader>aY", true, "Yank file ref for agent + prompt" },
}) do
    vim.keymap.set("n", m[1], function()
        copy_agent_ref({ prompt = m[2] })
    end, { desc = m[3] })
    vim.keymap.set("x", m[1], function()
        copy_agent_ref({ visual = true, prompt = m[2] })
    end, { desc = m[3]:gsub("file ref", "file + range ref") })
end
