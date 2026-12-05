return {
  'akinsho/flutter-tools.nvim',
  lazy = false,
  dependencies = {
    'nvim-lua/plenary.nvim',
    'stevearc/dressing.nvim', -- optional for better UI
  },
  config = function()
    require("flutter-tools").setup {
      flutter_path = "/opt/flutter/bin/flutter",
      lsp = {
        color_capabilities = true,
        on_attach = function(client, bufnr)
          local function map(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { noremap = true, silent = true, buffer = bufnr, desc = desc })
          end

          map("n", "<leader>Fr", "<cmd>FlutterRun<cr>", "Flutter Run")
          map("n", "<leader>FR", "<cmd>FlutterRestart<cr>", "Flutter Restart")
          map("n", "<leader>Fq", "<cmd>FlutterQuit<cr>", "Flutter Quit")
          map("n", "<leader>Fd", "<cmd>FlutterDevTools<cr>", "Flutter DevTools")
          map("n", "<leader>Fe", "<cmd>FlutterEmulators<cr>", "Flutter Emulators")
          map("n", "<leader>Fl", "<cmd>FlutterLogToggle<cr>", "Flutter Log Toggle")
        end,
        capabilities = require("cmp_nvim_lsp").default_capabilities(),
        settings = {
          showTodos = true,
          completeFunctionCalls = true,
          analysisExcludedFolders = {
            vim.fn.expand("$HOME/.pub-cache"),
            vim.fn.expand("$HOME/flutter"),
          },
          updateImportsOnRename = true,
          lineLength = 100,
        },
      },
      debugger = {
        enabled = false, -- change to true if you have nvim-dap
      },
      dev_log = {
        enabled = true,
        open_cmd = "tabedit", -- command to use to open the log buffer
      },
      widget_guides = {
        enabled = true,
      },
    }
  end,
}
