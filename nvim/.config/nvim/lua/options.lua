vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

vim.opt.termguicolors = true
vim.opt.fillchars = { eob = " " }

local theme_file = vim.fn.stdpath("config") .. "/lua/current-theme.lua"
if vim.fn.filereadable(theme_file) == 1 then
    require("current-theme")
else
    vim.cmd.colorscheme("ashen")
end

vim.cmd("set expandtab")
vim.cmd("set tabstop=4")
vim.cmd("set softtabstop=4")
vim.cmd("set shiftwidth=4")

vim.api.nvim_set_hl(0, "WinSeparator", { fg = "#323232", bg = "NONE" })
vim.api.nvim_set_hl(0, "ErrorMsg", { fg = "#C53030", bg = "NONE" })

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = "number"

vim.opt.showmode = false

vim.diagnostic.config({
    virtual_text = false,
    signs = true,
    underline = true,
    update_in_insert = false,
    severity_sort = true,
})

-- set Django template filetype for any .html file inside a "templates" folder
vim.api.nvim_create_autocmd({ "BufRead", "BufNewFile" }, {
    pattern = { "*.html" }, -- run for HTML files
    callback = function(opts)
        local path = vim.api.nvim_buf_get_name(opts.buf) or ""
        -- adjust the path check to match your OS path separator if needed
        if path:match("/templates/") or path:match("\\templates\\") then
            -- set buffer-local filetype to htmldjango (override whatever was set)
            vim.bo[opts.buf].filetype = "htmldjango"
        end
    end,
})

-- 2 space indentation for web filetypes
vim.api.nvim_create_autocmd("FileType", {
    pattern = { "javascript", "javascriptreact", "typescript", "typescriptreact", "dart", "json" },
    callback = function()
        vim.opt_local.shiftwidth = 2
        vim.opt_local.tabstop = 2
        vim.opt_local.softtabstop = 2
    end,
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = { "cpp" },
    callback = function()
        vim.opt_local.shiftwidth = 4
        vim.opt_local.tabstop = 4
        vim.opt_local.softtabstop = 4
        vim.opt_local.cinoptions = "Ns"
    end,
})

vim.env.DOTNET_CLI_TELEMETRY_OPTOUT = "1"

vim.treesitter.language.register("mermaid", "mermaid")
vim.treesitter.language.register("qmljs", { "qml" })

vim.filetype.add({
    extension = {
        razor = "razor",
        cshtml = "razor",
    },
})

vim.api.nvim_create_autocmd("FileType", {
    pattern = "markdown",
    callback = function()
        vim.opt_local.conceallevel = 2
    end,
})
--
-- vim.api.nvim_create_autocmd("FileType", {
--     pattern = "qml",
--     callback = function()
--         -- Set filetype option to load vim's built-in qml indent rules
--         vim.bo.indentexpr = "GetQmlIndent()"
--         vim.opt_local.autoindent = true
--         vim.opt_local.smartindent = true
--         vim.opt_local.tabstop = 4
--         vim.opt_local.shiftwidth = 4
--         vim.opt_local.expandtab = true
--         vim.opt_local.indentkeys = "0{,0},:,0#,!^F,o,O,e"
--     end,
-- })

-- Show backticks always in Markdown
vim.api.nvim_create_autocmd("FileType", {
  pattern = "markdown",
  callback = function()
    vim.opt_local.conceallevel = 0
  end,
})
