return {
  -- Auto-install essential LSP servers & formatters for instant IntelliSense
  {
    "mason-org/mason.nvim",
    opts = function(_, opts)
      opts.ensure_installed = opts.ensure_installed or {}
      vim.list_extend(opts.ensure_installed, {
        "pyright",
        "ruff",
        "vtsls",
        "html-lsp",
        "css-lsp",
        "json-lsp",
        "lua-language-server",
        "prettier",
        "shfmt",
      })
    end,
  },

  -- VS Code-style IntelliSense popup, Tab/Enter completion, ghost text & docs
  {
    "saghen/blink.cmp",
    opts = {
      keymap = {
        preset = "super-tab",
      },
      completion = {
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 150,
        },
        ghost_text = {
          enabled = true,
        },
      },
    },
  },
}
