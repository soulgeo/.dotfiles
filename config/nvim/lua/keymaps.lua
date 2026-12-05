-- vim.keymap.set("n", "<C-n>", ":Neotree toggle<CR>", { silent = true })
-- vim.keymap.set("n", "<C-n>", function()
--     require("neo-tree.command").execute({
--         toggle = true,
--         position = "left", -- request left
--         source = "filesystem", -- optional: choose source (filesystem, buffers, git_status)
--         -- you can also add 'dir = vim.loop.cwd()' to open at cwd, or 'reveal = true'
--     })
-- end, { desc = "Toggle Neo-tree" })
-- vim.keymap.set("n", "<leader>ex", function()
--     require("neo-tree.command").execute({
--         toggle = true,
--         position = "float", -- request float
--         source = "filesystem", -- optional: choose source (filesystem, buffers, git_status)
--         -- you can also add 'dir = vim.loop.cwd()' to open at cwd, or 'reveal = true'
--     })
-- end, { desc = "Toggle Neo-tree (float)" })
vim.keymap.set("i", "jk", "<Esc>", { noremap = true, silent = true })

vim.keymap.set("n", "K", vim.lsp.buf.hover, {})
vim.keymap.set("n", "gd", vim.lsp.buf.definition, {})
vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, {})
vim.keymap.set({ "n", "v" }, "<leader>gf", vim.lsp.buf.format, {})
vim.keymap.set({ "n", "v" }, "y", '"+y', { noremap = true, silent = true })
vim.keymap.set({ "n", "v" }, "p", '"+p', { noremap = true, silent = true })
vim.keymap.set({ "n", "v" }, "d", '"+d', { noremap = true, silent = true })

-- Center line at screen after vertical movement
vim.keymap.set({ "n", "v" }, "<C-d>", "<C-d>zz", { noremap = true, silent = true })
vim.keymap.set({ "n", "v" }, "<C-u>", "<C-u>zz", { noremap = true, silent = true })
vim.keymap.set({ "n", "v" }, "n", "nzzzv", { noremap = true, silent = true })
vim.keymap.set({ "n", "v" }, "N", "Nzzzv", { noremap = true, silent = true })

-- Kill last search highlight
vim.keymap.set("n", "<Esc>", "<Esc>:noh<CR>", { noremap = true, silent = true })

-- Themery
vim.keymap.set("n", "<leader>th", ":Themery<CR>", { noremap = true, silent = true })

-- Save without formatting
vim.keymap.set("n", "<leader>sn", "<cmd>noautocmd w<CR>", { desc = "Save without formatting" })

-- Twilight
vim.keymap.set("n", "<leader>tw", ":Twilight<CR>", { noremap = true, silent = true })

-- Diagnostics
vim.keymap.set("n", "<leader>dg", vim.diagnostic.open_float, {})

-- Go Errors
vim.keymap.set("n", "<leader>ee", "oif err != nil {<CR>}<Esc>Oreturn err<Esc>")
vim.keymap.set("n", "<leader>ef", 'oif err != nil {<CR>}<Esc>Olog.Fatalf("error: %s\\n", err.Error())<Esc>jj')
vim.keymap.set("n", "<leader>el", 'oif err != nil {<CR>}<Esc>O.logger.Error("error", "error", err)<Esc>jj')

-- Split Screen
vim.keymap.set("n", "<leader>sv", ":vsplit<CR>", { noremap = true, silent = true })
vim.keymap.set("n", "<leader>sh", ":split<CR>", { noremap = true, silent = true })

-- Navigate buffers
vim.keymap.set('n', 'H', ':bprevious<CR>', { desc = 'Prev buffer', noremap = true, silent = true })
vim.keymap.set('n', 'L', ':bnext<CR>', { desc = 'Next buffer', noremap = true, silent = true })

-- Obsidian
vim.keymap.set("n", "<leader>gb", ":ObsidianBacklinks<CR>", { desc = "Obsidian: Show Backlinks" })
