return {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
        require("catppuccin").setup({
            transparent_background = true,
            integrations = {
                telescope = {
                    enabled = true,
                },
            },
            custom_highlights = function(colors)
                return {
                    NormalFloat = { bg = colors.mantle },
                    FloatBorder = { fg = colors.surface2, bg = "none" },
                    TelescopeNormal = { bg = "none" },
                    TelescopeBorder = { bg = "none" },
                    TelescopePromptNormal = { bg = "none" },
                    TelescopePromptBorder = { bg = "none" },
                    TelescopeResultsNormal = { bg = "none" },
                    TelescopeResultsBorder = { bg = "none" },
                    TelescopePreviewNormal = { bg = "none" },
                    TelescopePreviewBorder = { bg = "none" },
                }
            end,
        })
    end,
}
