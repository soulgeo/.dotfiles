return {
    "rcarriga/nvim-notify",
    config = function()
        local normal_hl = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
        local bg_hex = normal_hl.bg and string.format("#%06x", normal_hl.bg) or "#1e1e2e"
        local notify = require("notify")
        notify.setup({
            render = "compact",
            stages = "fade",
            timeout = 3000,
            fps = 60,
            background_colour = bg_hex,
        })
        vim.notify = notify
    end,
}
