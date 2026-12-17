-- In Herdr, follow its theme: the theme-sync mod
-- (~/.config/herdr-app/mods/theme-sync) writes "<background hex> <dark|light>"
-- to this file on every theme change. The background picks the tokyonight style,
-- so Tokyo Night and Tokyo Night Moon (both dark) switch nvim too. Herdr's OSC 11
-- reply doesn't carry the theme's background, so the terminal can't tell them apart.
local herdr_file = vim.fs.normalize("~/.config/herdr-app/data/theme-sync/current")
local styles_by_bg = { ["#1a1b26"] = "night", ["#222436"] = "moon", ["#24283b"] = "storm", ["#e1e2e7"] = "day" }

-- Sets tokyonight's style and 'background' from the Herdr file; true if it did.
local function use_herdr_theme()
    local f = io.open(herdr_file)
    if not f then
        return false
    end
    local line = f:read("*l") or ""
    f:close()
    local style = styles_by_bg[(line:match("^(#%x+)") or ""):lower()]
    local ok, config = pcall(require, "tokyonight.config")
    if not (style and ok) then
        return false
    end
    if style ~= "day" then
        config.options.style = style -- the dark style; light is always "day" (colors/tokyonight.lua)
    end
    vim.o.background = style == "day" and "light" or "dark"
    return true
end

local in_herdr = vim.env.__CFBundleIdentifier == "dev.herdr.app"
if in_herdr then
    use_herdr_theme()
end

if not pcall(vim.cmd.colorscheme, "tokyonight") then
    vim.cmd.colorscheme("default")
    vim.o.background = "dark"
end

-- nvim follows the terminal's light/dark (OSC 11) by flipping 'background', but
-- that alone doesn't reload the colorscheme: Normal/StatusLine stay on the old
-- palette, and lualine rebuilds from those stale groups (wrong badge text colour).
-- Re-applying the scheme refreshes every group and fires ColorScheme for lualine.
-- (tokyonight names itself "tokyonight-<style>", hence the prefix match.)
local function reapply()
    if (vim.g.colors_name or ""):match("^tokyonight") then
        vim.cmd.colorscheme("tokyonight")
    end
end

vim.api.nvim_create_autocmd("OptionSet", {
    pattern = "background",
    callback = function()
        vim.schedule(reapply)
    end,
})

-- Watch the folder, not the file: Herdr replaces the file on every write.
if in_herdr then
    local watcher = vim.uv.new_fs_event()
    if watcher then
        watcher:start(vim.fs.dirname(herdr_file), {}, function()
            vim.schedule(function()
                if use_herdr_theme() then
                    reapply()
                end
            end)
        end)
    end
end
