return {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
    config = function()
        require("catppuccin").setup({
            transparent_background = true,
            custom_highlights = function(colors)
                return {
                    NormalFloat = { bg = colors.mantle },
                    FloatBorder = { fg = colors.surface2, bg = "none" },
                }
            end,
        })
    end,
}
