return {
    "epwalsh/obsidian.nvim",
    version = "*",
    lazy = true,
    event = {
      "BufReadPre " .. vim.fn.expand "~" .. "/notes/*.md",
      "BufNewFile " .. vim.fn.expand "~" .. "/notes/*.md",
    },
    dependencies = {
        "nvim-lua/plenary.nvim",
        "hrsh7th/nvim-cmp",
    },
    opts = {
        workspaces = {
            {
                name = "notes",
                path = "~/notes",
            },
        },
        daily_notes = {
            folder = "dailies",
            default_tags = { "daily-notes" },
        },
    },
}
