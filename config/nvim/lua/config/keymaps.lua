-- Keymaps are automatically loaded on the VeryLazy event
-- Custom beginner-friendly & VS Code-familiar keymaps

local function save_file_smart()
  local name = vim.api.nvim_buf_get_name(0)
  if name ~= "" then
    vim.cmd("write")
    return
  end

  local default_dir = vim.fn.getcwd() .. "/"
  vim.ui.input({ prompt = "Save file as (path/name.ext): ", default = default_dir, completion = "file" }, function(input)
    if not input or input == "" then
      return
    end
    local full = vim.fn.expand(input)
    local dir = vim.fn.fnamemodify(full, ":h")
    if dir ~= "" and vim.fn.isdirectory(dir) == 0 then
      vim.fn.mkdir(dir, "p")
    end
    vim.cmd("write " .. vim.fn.fnameescape(full))
    vim.cmd("filetype detect")
    vim.notify("Saved: " .. full, vim.log.levels.INFO)
  end)
end

local function new_file_prompt()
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
end

-- Smart Ctrl+S: saves immediately if named, or pops up Save-As prompt if unnamed!
vim.keymap.set({ "n", "i", "v" }, "<C-s>", function()
  vim.cmd("stopinsert")
  save_file_smart()
end, { desc = "Smart Save (prompts for filename if new)" })

-- Ctrl+N: Create & open a new named file anywhere (auto-creates folders + starts Insert mode!)
vim.keymap.set({ "n", "i" }, "<C-n>", function()
  vim.cmd("stopinsert")
  new_file_prompt()
end, { desc = "New Named File" })

-- Ctrl+B: Toggle file explorer tree (just like VS Code!)
vim.keymap.set({ "n", "i" }, "<C-b>", function()
  vim.cmd("stopinsert")
  Snacks.explorer()
end, { desc = "Toggle File Explorer" })

-- Ctrl+Q: Quit cleanly
vim.keymap.set({ "n", "i" }, "<C-q>", "<cmd>qa<cr>", { desc = "Quit Neovim" })
