-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

vim.keymap.set("i", "jk", "<Esc>", { desc = "Exit Insert mode" })

-- Run current Python file in floating terminal (Python buffers only; <leader>r is the refactor group)
vim.api.nvim_create_autocmd("FileType", {
  pattern = "python",
  callback = function(ev)
    vim.keymap.set("n", "<leader>rr", function()
      require("toggleterm.terminal").Terminal
        :new({ cmd = "python3 " .. vim.fn.shellescape(vim.fn.expand("%:p")), direction = "float", close_on_exit = false })
        :toggle()
    end, { buffer = ev.buf, desc = "Run Python File" })
  end,
})
vim.keymap.set("v", "<leader>XX", "<Plug>(nvim-surround-visual)", { desc = "Surround Selection (Leader XX)" })

-- Open current file in its default app (on WSL: the Windows app, through wslview)
vim.keymap.set("n", "<leader>fo", function()
  local file = vim.api.nvim_buf_get_name(0)
  if file == "" then
    vim.notify("Buffer has no file", vim.log.levels.WARN)
    return
  end
  vim.ui.open(file)
end, { desc = "Open File in Default App" })

-- Change the working directory to the folder of the file being edited
-- (from a terminal/explorer window it uses the last file you were in)
vim.keymap.set("n", "<leader>fd", function()
  local file = vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) or ""
  if file == "" then
    local bufs = vim.tbl_filter(function(b)
      return b.name ~= "" and vim.bo[b.bufnr].buftype == ""
    end, vim.fn.getbufinfo({ buflisted = 1 }))
    table.sort(bufs, function(a, b)
      return a.lastused > b.lastused
    end)
    file = bufs[1] and bufs[1].name or ""
  end
  if file == "" then
    vim.notify("No file to take the folder from", vim.log.levels.WARN)
    return
  end
  local dir = vim.fn.fnamemodify(file, ":p:h")
  vim.cmd.cd(vim.fn.fnameescape(dir))
  vim.notify("cwd: " .. dir)
end, { desc = "cd to File's Folder" })

-- Line numbers (re-applied after every colorscheme change, which would reset it)
local function line_nr_color()
  vim.api.nvim_set_hl(0, "LineNr", { fg = "#b4befe" })
end
line_nr_color()
vim.api.nvim_create_autocmd("ColorScheme", { callback = line_nr_color })
