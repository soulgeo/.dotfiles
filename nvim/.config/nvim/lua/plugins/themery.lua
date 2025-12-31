return {
    "zaldih/themery.nvim",
    lazy = false,
    config = function()
        require("themery").setup({
            themes = { "ashen", "catppuccin" },
            livePreview = true,
        })
    end,
}
