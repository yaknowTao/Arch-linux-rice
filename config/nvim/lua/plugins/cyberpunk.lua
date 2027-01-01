return {
  -- Transparent frosted-glass Tokyo Night (inherits Alacritty's live wallpaper blur!)
  {
    "folke/tokyonight.nvim",
    opts = {
      style = "night",
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
    },
  },

  -- Live Animated HD Braille Anime Dashboard!
  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        width = 84,
        preset = {
          keys = {
            { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
            {
              icon = " ",
              key = "n",
              desc = "New File (asks for name!)",
              action = function()
                local default_dir = vim.fn.getcwd() .. "/"
                vim.ui.input({ prompt = "New file path (e.g. ~/code/app.py): ", default = default_dir, completion = "file" }, function(input)
                  if not input or input == "" then
                    return
                  end
                  local full = vim.fn.expand(input)
                  local dir = vim.fn.fnamemodify(full, ":h")
                  if dir ~= "" and vim.fn.isdirectory(dir) == 0 then
                    vim.fn.mkdir(dir, "p")
                  end
                  vim.cmd("edit " .. vim.fn.fnameescape(full))
                  vim.cmd("startinsert")
                end)
              end,
            },
            { icon = " ", key = "g", desc = "Find Text", action = ":lua Snacks.dashboard.pick('live_grep')" },
            { icon = " ", key = "r", desc = "Recent Files", action = ":lua Snacks.dashboard.pick('oldfiles')" },
            { icon = " ", key = "c", desc = "Config", action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})" },
            { icon = " ", key = "s", desc = "Restore Session", section = "session" },
            { icon = " ", key = "x", desc = "Lazy Extras", action = ":LazyExtras" },
            { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy" },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
        sections = {
          {
            section = "terminal",
            cmd = "/home/melancholic/.local/bin/nvim-spike-player",
            height = 22,
            width = 84,
            padding = 1,
            ttl = 0,
          },
          { section = "keys", gap = 1, padding = 1 },
          { section = "startup" },
        },
      },
    },
  },
}
