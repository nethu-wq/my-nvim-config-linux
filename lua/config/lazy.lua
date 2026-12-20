local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local lazyrepo = "https://github.com/folke/lazy.nvim.git"
  local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({
      { "Failed to clone lazy.nvim:\n", "ErrorMsg" },
      { out, "WarningMsg" },
      { "\nPress any key to exit..." },
    }, true, {})
    vim.fn.getchar()
    os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- Root reads this same config through a symlink (/root/.config/nvim). Keep root's lockfile in
-- root's own state dir, seeded from ours, so running as root never rewrites lazy-lock.json here
-- and leaves it owned by root.
local uv = vim.uv or vim.loop
local lockfile = vim.fn.stdpath("config") .. "/lazy-lock.json"
if uv.getuid() == 0 then
  local root_lock = vim.fn.stdpath("state") .. "/lazy-lock.json"
  if not uv.fs_stat(root_lock) then
    vim.fn.mkdir(vim.fn.stdpath("state"), "p")
    uv.fs_copyfile(vim.fn.resolve(lockfile), root_lock)
  end
  lockfile = root_lock
end

require("lazy").setup({
  lockfile = lockfile,
  spec = {
    { "LazyVim/LazyVim", import = "lazyvim.plugins" },
    { import = "plugins" },
  },
  defaults = {
    lazy = false,
    version = false,
  },
  install = { colorscheme = { "catppuccin", "habamax" } },
  checker = { enabled = true, notify = false },
  -- Lazy's default on Linux is no limit: ~90 git fetches at once, and the connection drops
  -- many of them (GnuTLS handshake failed / HTTP2 framing errors). 8 at a time gets through.
  concurrency = 8,
  performance = {
    rtp = {
      disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" },
    },
  },
})
