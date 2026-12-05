-- ~/.config/nvim/lua/theme_overrides.lua
local M = {}

local transparent_groups = {
    -- Gutter & line numbers
    "LineNr",
    "LineNrAbove",
    "LineNrBelow",
    "CursorLineNr",
    "SignColumn",
    "FoldColumn",

    -- Floating windows & popups
    "NormalFloat",
    "FloatBorder",
    "FloatTitle",

    -- Telescope
    "TelescopeNormal",
    "TelescopeBorder",
    "TelescopeTitle",
    "TelescopePromptNormal",
    "TelescopePromptBorder",
    "TelescopePromptTitle",
    "TelescopeResultsNormal",
    "TelescopeResultsBorder",
    "TelescopeResultsTitle",
    "TelescopePreviewNormal",
    "TelescopePreviewBorder",
    "TelescopePreviewTitle",

    -- Statusline
    "StatusLine",
    "StatusLineNC",

    -- Notify
    "NotifyBackground"
}

function M.apply()
    for _, group in ipairs(transparent_groups) do
        local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
        if ok then
            hl.bg = nil
            hl.ctermbg = nil
            vim.api.nvim_set_hl(0, group, hl)
        else
            vim.api.nvim_set_hl(0, group, { bg = "none", ctermbg = "none" })
        end
    end
end

function M.setup()
    M.apply()
    vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "*",
        callback = function()
            M.apply()
        end,
    })
end

return M
