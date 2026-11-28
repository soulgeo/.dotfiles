vim.diagnostic.config({
    virtual_text = false,
})
vim.env.YAZI_CONFIG_HOME = vim.fn.expand("~/.config/yazi-nvim")
require("config.lazy")
require("theme-overrides").setup()

require("options")
require("keymaps")
