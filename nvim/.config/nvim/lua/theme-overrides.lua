-- ~/.config/nvim/lua/theme_overrides.lua
local M = {}

local transparent_groups = {
  "NormalFloat",
  "FloatBorder",
  "FloatTitle",
  "TelescopeNormal",
  "TelescopeBorder",
  "TelescopeTitle",
  "TelescopePromptNormal",
  "TelescopePromptBorder",
  "TelescopePromptTitle",
  "TelescopeResultsNormal",
  "TelescopeResultsBorder",
  "TelescopeResultsTitle",
  "TelescopePreviewNormal",
  "TelescopePreviewBorder",
  "TelescopePreviewTitle",
}

function M.apply()
  for _, group in ipairs(transparent_groups) do
    vim.api.nvim_set_hl(0, group, { bg = "none", ctermbg = "none" })
  end
  vim.api.nvim_set_hl(0, "StatusLine", { bg = "none", ctermbg = "none" })
  vim.api.nvim_set_hl(0, "StatusLineNC", { bg = "none", ctermbg = "none" })
end

function M.setup()
  M.apply()
  vim.api.nvim_create_autocmd("ColorScheme", {
    pattern = "*",
    callback = function()
      M.apply()
    end,
  })
end

return M
