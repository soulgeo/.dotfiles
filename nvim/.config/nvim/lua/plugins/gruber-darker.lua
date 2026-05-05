return {
  "blazkowolf/gruber-darker.nvim",
  lazy = false,
  priority = 1000,
  config = function()
    require("gruber-darker").setup({
    })
    
    -- Manually force transparency for Gruber Darker
    local function apply_transparency()
      if vim.g.colors_name == "gruber-darker" then
        vim.api.nvim_set_hl(0, "Normal", { bg = "none" })
        vim.api.nvim_set_hl(0, "NormalNC", { bg = "none" })
        vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none" })
        vim.api.nvim_set_hl(0, "FloatBorder", { bg = "none" })
        vim.api.nvim_set_hl(0, "SignColumn", { bg = "none" })
        vim.api.nvim_set_hl(0, "EndOfBuffer", { bg = "none" })
      end
    end

    vim.api.nvim_create_autocmd("ColorScheme", {
        pattern = "gruber-darker",
        callback = apply_transparency,
    })
    
    -- Apply immediately if already loaded
    apply_transparency()
  end,
}
