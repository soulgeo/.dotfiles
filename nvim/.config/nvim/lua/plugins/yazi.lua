return {
    "mikavilpas/yazi.nvim",
    version = "*",
    event = "VeryLazy",
    dependencies = {
        { "nvim-lua/plenary.nvim", lazy = true },
    },
    keys = {
        {
            "<C-n>",
            mode = { "n", "v" },
            "<cmd>Yazi<cr>",
            desc = "Open yazi at the current file",
        },
        {
            "<leader>cw",
            "<cmd>Yazi cwd<cr>",
            desc = "Open the file manager in nvim's working directory",
        },
        {
            "<c-up>",
            "<cmd>Yazi toggle<cr>",
            desc = "Resume the last yazi session",
        },
    },
    ---@type YaziConfig | {}
    opts = {
        yazi_cmd = "yazi-nvim",

        open_for_directories = false,
        keymaps = {
            show_help = "<f1>",
        },
        hooks = {
            yazi_opened = function(_, yazi_buffer_id, _)
                local wins = vim.fn.win_findbuf(yazi_buffer_id)
                if wins and #wins > 0 then
                    for _, win in ipairs(wins) do
                        vim.api.nvim_win_set_option(
                            win,
                            "winhighlight",
                            "NormalFloat:Normal,FloatBorder:Normal"
                        )
                    end
                end
            end,
        },
    },
    init = function()
        vim.g.loaded_netrwPlugin = 1
    end,
}
