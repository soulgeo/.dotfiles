return {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function()
        local function get_theme()
            if vim.g.colors_name == "ashen" then
                local custom = require("lualine.themes.horizon")

                custom.normal.a.bg = "#B4B4B4"
                custom.insert.a.bg = "#4A8B8B"
                custom.visual.a.bg = "#DF6464"
                custom.command.a.bg = "#D87C4A"
                custom.replace.a.bg = "#E49A44"
                custom.inactive.a.bg = "none"

                custom.normal.b.bg = "#121212"
                custom.insert.b.bg = "#121212"
                custom.visual.b.bg = "#121212"
                custom.command.b.bg = "#121212"
                custom.replace.b.bg = "#121212"
                custom.inactive.b.bg = "#121212"

                custom.normal.c.bg = "none"
                custom.insert.c.bg = "none"
                custom.visual.c.bg = "none"
                custom.command.c.bg = "none"
                custom.replace.c.bg = "none"
                custom.inactive.c.bg = "none"
                return custom
            elseif vim.g.colors_name == "gruvbox" then
                local custom = require("lualine.themes.gruvbox")
                custom.normal.c.bg = "none"
                custom.insert.c.bg = "none"
                custom.visual.c.bg = "none"
                custom.command.c.bg = "none"
                custom.replace.c.bg = "none"
                custom.inactive.c.bg = "none"
                return custom
            elseif vim.g.colors_name == "catppuccin" then
                local custom = require("lualine.themes.catppuccin")
                custom.normal.c.bg = "none"
                custom.insert.c.bg = "none"
                custom.visual.c.bg = "none"
                custom.command.c.bg = "none"
                custom.replace.c.bg = "none"
                custom.inactive.c.bg = "none"
                return custom
            else
                return "auto"
            end
        end

        require("lualine").setup({
            options = {
                theme = get_theme(),
            },
            sections = {
                lualine_a = { "mode" },
                lualine_b = { "branch" },
                lualine_c = { "filename" },
                lualine_x = {
                    {
                        function()
                            -- wrap call so plugin can be lazy-loaded safely
                            return require("lsp-progress").progress()
                        end,
                        color = { gui = "bold" },
                    },
                },
                lualine_y = { "diagnostics", "encoding", "filetype" },
                lualine_z = { "location" },
            },
        })
        -- and make sure lualine refreshes when progress updates:
        vim.api.nvim_create_augroup("lualine_augroup", { clear = true })
        vim.api.nvim_create_autocmd("User", {
            group = "lualine_augroup",
            pattern = "LspProgressStatusUpdated",
            callback = require("lualine").refresh,
        })
        -- Clear StatusLine/StatusLineNC backgrounds (use hi! to cover both GUI/cterm)
        local function clear_statusline_bg()
            vim.cmd([[
                silent! hi! StatusLine guibg=NONE ctermbg=NONE
                silent! hi! StatusLineNC guibg=NONE ctermbg=NONE
            ]])
        end

        -- Apply now and whenever colorscheme changes (prevents overrides)
        clear_statusline_bg()
        vim.api.nvim_create_autocmd("ColorScheme", {
            pattern = "*",
            callback = function()
                clear_statusline_bg()
                require("lualine").setup({
                    options = {
                        theme = get_theme(),
                    },
                })
            end,
        })
    end,
}
