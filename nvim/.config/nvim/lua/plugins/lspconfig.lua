return {
    {
        "mason-org/mason.nvim",
        opts = {},
        config = function()
            require("mason").setup({
                registries = {
                    "github:mason-org/mason-registry",
                    "github:Crashdummyy/mason-registry",
                },
            })
        end,
    },
    {
        "mason-org/mason-lspconfig.nvim",
        opts = {},
        dependencies = {
            { "mason-org/mason.nvim", opts = {} },
            "neovim/nvim-lspconfig",
        },
        config = function()
            require("config.mason-lspconfig")
        end,
    },
    {
        "neovim/nvim-lspconfig",
        opts = {
            diagnostics = { virtual_text = false },
        },
        config = function()
            require("config.lspconfig")
        end,
    },
    {
        "seblyng/roslyn.nvim",
        ---@module 'roslyn.config'
        ---@type RoslynNvimConfig
        opts = {
            -- your configuration comes here; leave empty for default settings
        }
    },
    -- {
    --     "seblyng/roslyn.nvim",
    --     ft = { "cs" },
    --     config = function()
    --         require("roslyn").setup({
    --             filetypes = { "cs" },
    --             filewatching = false,
    --             broad_search = false,
    --             settings = {
    --                 ["csharp|completion"] = {
    --                     dotnet_show_completion_items_from_unimported_namespaces = false,
    --                     dotnet_show_name_completion_suggestions = false,
    --                 },
    --                 ["csharp|background_analysis"] = {
    --                     dotnet_analyzer_diagnostics_scope = "openFiles",
    --                     dotnet_compiler_diagnostics_scope = "openFiles",
    --                 },
    --                 ["csharp|inlay_hints"] = {
    --                     csharp_enable_inlay_hints_for_implicit_object_creation = false,
    --                     csharp_enable_inlay_hints_for_implicit_variable_types = false,
    --                     csharp_enable_inlay_hints_for_lambda_parameter_types = false,
    --                     csharp_enable_inlay_hints_for_types = false,
    --                     dotnet_enable_inlay_hints_for_indexer_parameters = false,
    --                     dotnet_enable_inlay_hints_for_literal_parameters = false,
    --                     dotnet_enable_inlay_hints_for_object_creation_parameters = false,
    --                     dotnet_enable_inlay_hints_for_other_parameters = false,
    --                     dotnet_enable_inlay_hints_for_parameters = false,
    --                 },
    --                 ["csharp|code_lens"] = {
    --                     dotnet_enable_references_code_lens = false,
    --                 },
    --             },
    --             on_attach = function(client)
    --                 client.server_capabilities.semanticTokensProvider = nil
    --             end,
    --             capabilities = vim.tbl_deep_extend("force", require("cmp_nvim_lsp").default_capabilities(), {
    --                 textDocument = {
    --                     completion = {
    --                         completionItem = {
    --                             snippetSupport = false
    --                         }
    --                     }
    --                 }
    --             }),
    --             flags = {
    --                 debounce_text_changes = 800,
    --             },
    --         })
    --
    --         -- Force roslyn to ONLY attach to C# files, completely ignoring razor/cshtml
    --         vim.lsp.config("roslyn", {
    --             filetypes = { "cs" },
    --         })
    --     end,
    -- },
}
