return {
  "nvim-lualine/lualine.nvim",
  dependencies = { "nvim-tree/nvim-web-devicons" },
  config = function()
    local function transparent_c(tbl)
      if type(tbl) ~= "table" then
        return tbl
      end
      for _, mode in ipairs({ "normal", "insert", "visual", "replace", "command", "terminal", "inactive" }) do
        if type(tbl[mode]) == "table" and type(tbl[mode].c) == "table" then
          tbl[mode].c.bg = "none"
        end
      end
      return tbl
    end

    local custom_palettes = {
      ashen = function()
        local t = vim.deepcopy(require("lualine.themes.horizon"))
        t.normal.a.bg = "#B4B4B4"
        t.insert.a.bg = "#4A8B8B"
        t.visual.a.bg = "#DF6464"
        t.command.a.bg = "#D87C4A"
        t.replace.a.bg = "#E49A44"
        t.inactive.a.bg = "none"
        for _, mode in ipairs({ "normal", "insert", "visual", "replace", "command", "inactive" }) do
          if t[mode] and t[mode].b then
            t[mode].b.bg = "#121212"
          end
        end
        return transparent_c(t)
      end,
      ["gruber-darker"] = function()
        local modes = {
          normal = "#ffdd33",
          insert = "#73c936",
          visual = "#9e95c7",
          replace = "#f43841",
          command = "#cc8c3c",
        }
        local out = {}
        for mode, accent in pairs(modes) do
          out[mode] = {
            a = { fg = "#181818", bg = accent, gui = "bold" },
            b = { fg = "#f4f4f1", bg = "#282828" },
            c = { fg = "#f4f4f1", bg = "none" },
          }
        end
        out.inactive = {
          a = { fg = "#95a99f", bg = "#181818", gui = "bold" },
          b = { fg = "#95a99f", bg = "#181818" },
          c = { fg = "#95a99f", bg = "none" },
        }
        return out
      end,
    }

    local function resolve_theme()
      local name = vim.g.colors_name or ""
      if custom_palettes[name] then
        return custom_palettes[name]()
      end

      -- Try matching lualine theme (handles e.g. "tokyonight-night" -> "tokyonight" fallback)
      for _, candidate in ipairs({ name, name:match("^[^-]+") }) do
        if candidate and candidate ~= "" then
          local ok, mod = pcall(require, "lualine.themes." .. candidate)
          if ok and type(mod) == "table" then
            return transparent_c(vim.deepcopy(mod))
          end
        end
      end

      return "auto"
    end

    local function clear_statusline_bg()
      vim.api.nvim_set_hl(0, "StatusLine", { bg = "none", ctermbg = "none" })
      vim.api.nvim_set_hl(0, "StatusLineNC", { bg = "none", ctermbg = "none" })
    end

    require("lualine").setup({
      options = {
        theme = resolve_theme(),
      },
      sections = {
        lualine_a = { "mode" },
        lualine_b = { "branch" },
        lualine_c = { "filename" },
        lualine_x = {
          {
            function()
              return require("lsp-progress").progress()
            end,
            color = { gui = "bold" },
          },
        },
        lualine_y = { "diagnostics", "encoding", "filetype" },
        lualine_z = { "location" },
      },
    })

    local group = vim.api.nvim_create_augroup("lualine_augroup", { clear = true })

    vim.api.nvim_create_autocmd("User", {
      group = group,
      pattern = "LspProgressStatusUpdated",
      callback = function()
        require("lualine").refresh()
      end,
    })

    clear_statusline_bg()
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = group,
      pattern = "*",
      callback = function()
        clear_statusline_bg()
        require("lualine").setup({
          options = {
            theme = resolve_theme(),
          },
        })
      end,
    })
  end,
}
