return {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    event = { "BufReadPre", "BufNewFile" },
    config = function()
        local ts = require("nvim-treesitter")

        -- Configure installation
        ts.setup({})

        -- Maintain your custom filetype mapping
        vim.filetype.add({ extension = { axaml = "xml" } })

        -- Shims for compatibility with plugins (like Telescope) not yet updated for nvim-treesitter main branch
        local ts_configs = {
            is_enabled = function(module, lang, bufnr)
                if module ~= "highlight" then return false end
                if not lang or lang == "" then return false end
                local installed = ts.get_installed()
                return vim.tbl_contains(installed, lang)
            end,
            get_module = function(name)
                return {
                    enable = true,
                    additional_vim_regex_highlighting = false,
                }
            end,
            setup = function() end,
        }
        package.loaded["nvim-treesitter.configs"] = ts_configs

        local ts_parsers = require("nvim-treesitter.parsers")
        if not ts_parsers.ft_to_lang then
            ts_parsers.ft_to_lang = function(ft)
                return vim.treesitter.language.get_lang(ft) or ft
            end
        end
        if not ts_parsers.get_parser then
            ts_parsers.get_parser = function(bufnr, lang)
                local has_parser, parser = pcall(vim.treesitter.get_parser, bufnr, lang)
                return has_parser and parser or nil
            end
        end

        -- Explicitly enable treesitter features via autocommand
        vim.api.nvim_create_autocmd("FileType", {
            group = vim.api.nvim_create_augroup("TreesitterSetup", { clear = true }),
            callback = function(args)
                local bufnr = args.buf
                local ft = vim.bo[bufnr].filetype
                
                -- Skip common non-code filetypes to avoid noise
                if ft == "" or ft == "alpha" or ft == "gitcommit" then
                    return
                end

                local lang = vim.treesitter.language.get_lang(ft) or ft

                -- Only attempt to start treesitter if the parser is installed
                local installed = ts.get_installed()
                if vim.tbl_contains(installed, lang) then
                    -- Use pcall as a safety measure
                    pcall(vim.treesitter.start, bufnr, lang)

                    -- Enable Treesitter indentation
                    -- Except for ruby, as per your old configuration
                    if ft ~= "ruby" then
                        vim.bo[bufnr].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
                    end
                end
            end,
        })
    end,
}
