return {
  "nyoom-engineering/oxocarbon.nvim",
  build = false,
  config = function()
    local function set_transparent()
      for _, group in ipairs({ "Normal", "NormalFloat", "NormalNC" }) do
        vim.api.nvim_set_hl(0, group, { bg = "NONE" })
      end
    end

    vim.api.nvim_create_autocmd("ColorScheme", {
      callback = set_transparent,
    })
    set_transparent()
  end,
}
