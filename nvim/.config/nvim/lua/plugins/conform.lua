return {
    {
        "stevearc/conform.nvim",
        keys = {
            {
                "<leader>fm",
                function()
                    require("conform").format({ lsp_fallback = true })
                end,
                mode = "n",
                desc = "Format buffer",
            },
        },
        opts = require("config.conform"),
    },
    {
        "zapling/mason-conform.nvim",
        event = "VeryLazy",
        dependencies = { "conform.nvim" },
        config = function()
            require("config.mason-conform")
        end,
    },
}
