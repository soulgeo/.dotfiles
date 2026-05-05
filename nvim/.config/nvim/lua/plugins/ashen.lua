return {
    "ficcdaf/ashen.nvim",
    -- optional but recommended,
    -- pin to the latest stable release:
    lazy = false,
    priority = 1000,
    -- configuration is optional!
    opts = {
        transparent = true,
        hl = {
            merge_override = {
                Error = { "red_flame", nil },
                ErrorMsg = { "red_flame", nil },
                ["@tag"] = { "orange_glow", nil }, -- Default: All tags Orange
                ["@tag.builtin"] = { "orange_glow", nil }, -- Ensure builtins are Orange
                NormalFloat = { "g_3", "g_11" },
                FloatBorder = { "g_7", nil },
                -- ["@tag.delimiter"] = { "orange_glow", nil },
                -- ["@constructor"] = { "orange_glow", nil },
                -- htmlTagName = { "orange_glow", nil },
                -- htmlTag = { "orange_glow", nil },
                -- htmlEndTag = { "orange_glow", nil },
            },
        },
        plugins = {
            autoload = true,
            ---@type string[]
            override = {},
        },
    },
    config = function(_, opts)
        require("ashen").setup(opts)

        vim.api.nvim_create_autocmd("FileType", {
            pattern = { "javascriptreact", "typescriptreact" },
            callback = function()
                local current = vim.wo.winhighlight
                local override = "@tag:AshenBlue"
                if current == "" then
                    vim.wo.winhighlight = override
                else
                    vim.wo.winhighlight = current .. "," .. override
                end
            end,
        })
    end,
}
