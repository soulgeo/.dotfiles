local options = {
    formatters_by_ft = {
        lua = { "stylua" },
        python = { "isort", "black" },
        go = { "gofumpt", "golines" },
        -- Note: JavaScript, JSON, HTML, etc., are handled by the loop below
    },

    formatters = {
        black = {
            prepend_args = { "--fast", "--line-length", "80", "--skip-string-normalization" },
        },
        isort = {
            prepend_args = { "--profile", "black" },
        },
        ["goimports-reviser"] = {
            prepend_args = { "-rm-unused" },
        },
        golines = {
            prepend_args = { "--max-len=80" },
        },
    },

    format_on_save = {
        timeout_ms = 5000,
        lsp_fallback = true,
    },
}

-- === Helper to add all Prettier filetypes ===
-- This list covers all standard web/data formats
local prettier_filetypes = {
    "javascript",
    "javascriptreact",
    "typescript",
    "typescriptreact",
    "vue",
    "css",
    "scss",
    "less",
    "html",
    "json",
    "jsonc",
    "yaml",
    "markdown",
    "graphql",
}

-- Assign "prettierd" to all filetypes in the list
for _, ft in ipairs(prettier_filetypes) do
    options.formatters_by_ft[ft] = { "prettierd" }
end

return options
