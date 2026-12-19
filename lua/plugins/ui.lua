return {
  -- 1. Theme & Core LazyVim
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "rose-pine-moon",
    },
  },
  { "rose-pine/neovim", name = "rose-pine" },

  -- 4. Mason (LSP/Linter/Formatter Manager)
  {
    "mason-org/mason.nvim",
    opts = {
      -- tree-sitter-cli builds treesitter parsers. npm's copy doesn't work here: nvim picks its
      -- extensionless shell script, which Windows can't run (ENOENT). Mason's comes first on PATH.
      ensure_installed = { "shellcheck", "tree-sitter-cli" },
    },
  },

  -- 5. Transparency
  {
    "xiyaowong/transparent.nvim",
    -- On/off is remembered in stdpath("data")/transparent_cache, outside this repo, so a new
    -- install starts opaque. Start transparent when there's no saved choice yet;
    -- :TransparentToggle still saves and wins after that.
    init = function()
      if vim.fn.filereadable(vim.fn.stdpath("data") .. "/transparent_cache") == 0 then
        vim.g.transparent_enabled = true
      end
    end,
    config = function()
      require("transparent").setup({
        extra_groups = { "NormalFloat" },
      })
    end,
  },

  -- 6. UI Elements (Zen Mode, Rainbow Brackets)
  {
    "folke/zen-mode.nvim",
    opts = {
      window = { width = 0.85 },
      plugins = { twilight = { enabled = true } },
    },
    keys = { { "<leader>z", "<cmd>ZenMode<cr>", desc = "Zen Mode" } },
  },
  {
    "folke/twilight.nvim",
    opts = {
      dimming = { alpha = 0.25 },
      context = 10,
    },
    keys = { { "<leader>tw", "<cmd>Twilight<cr>", desc = "Twilight" } },
  },
  {
    "b0o/incline.nvim",
    event = "BufReadPre",
    config = function()
      local devicons = require("nvim-web-devicons")
      require("incline").setup({
        render = function(props)
          local fname = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
          if fname == "" then
            fname = "[No Name]"
          end
          local icon, color = devicons.get_icon_color(fname)
          return {
            icon and { icon, guifg = color } or "",
            icon and " " or "",
            { fname, guifg = "#cba6f7" },
          }
        end,
        window = {
          padding = { left = 1, right = 1 },
          margin = { horizontal = 1, vertical = 1 },
          placement = { horizontal = "right", vertical = "top" },
          winhighlight = { Normal = "NormalFloat" },
        },
      })
    end,
  },
  { "hiphish/rainbow-delimiters.nvim", event = "VeryLazy" },

  -- 7. Cursor Effects
  {
    -- Smear trail when cursor moves
    "sphamba/smear-cursor.nvim",
    event = "VeryLazy",
    opts = {
      legacy_computing_symbols_support = true,
    },
  },
  {
    -- Cursor flashes when jumping to a new location
    "DanilaMihailov/beacon.nvim",
    event = "VeryLazy",
  },

  -- 8. Animation
  {
    "nvim-mini/mini.animate",
    event = "VeryLazy",
    opts = {
      resize = { enable = true },
      -- scroll disabled: neoscroll handles it (fixes gg/f bugs)
      scroll = { enable = false },
      -- cursor disabled: smear-cursor + beacon already animate cursor movement/jumps
      cursor = { enable = false },
    },
  },
  {
    "karb94/neoscroll.nvim",
    config = function()
      require("neoscroll").setup({
        mappings = { "<C-u>", "<C-d>", "<C-b>", "<C-f>", "<C-y>", "<C-e>", "zt", "zz", "zb" },
        hide_cursor = false,
        stop_eof = true,
        cursor_scrolls_alone = true,
        easing_function = "quadratic",
      })
    end,
  },

  -- 9. Utilities

  -- 9. Snacks Dashboard
  {
    "folke/snacks.nvim",
    opts = {
      -- neoscroll and hlchunk already handle these; LazyVim enables both by default
      scroll = { enabled = false },
      indent = { enabled = false },
      -- show images (png/jpg/gif/webp...) inside nvim; WezTerm supports it, ImageMagick converts formats
      -- pdf left out (config/documents.lua shows it as text); video left out (needs ffmpeg)
      image = {
        enabled = true,
        formats = { "png", "jpg", "jpeg", "gif", "bmp", "webp", "tiff", "heic", "avif", "icns" },
      },
      dashboard = {
        enabled = true,
        sections = {
          { section = "header" },
          { section = "keys", gap = 1, padding = 1 },
          { section = "startup" },
        },
        preset = {
          header = [[
 ███╗  ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
 ████╗ ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
 ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
 ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
 ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
 ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],
        },
      },
    },
  },

  -- 10. Fun Stuff (Duck & Snow)
  {
    "tamton-aquib/duck.nvim",
    keys = {
      { "<leader>D", "", desc = "+duck" },
      {
        "<leader>Dd",
        function()
          require("duck").hatch("🐧", 5)
        end,
        desc = "Hatch",
      },
      {
        "<leader>DK",
        function()
          require("duck").cook()
        end,
        desc = "Cook",
      },
      {
        "<leader>DA",
        function()
          require("duck").cook_all()
        end,
        desc = "Cook All",
      },
    },
  },
  { "folke/drop.nvim", lazy = true },

  -- 11. Helper Tools
  {
    "mg979/vim-visual-multi",
    init = function()
      vim.g.VM_maps = { ["Find Under"] = "<C-n>", ["Add Cursor Up"] = "<C-Up>", ["Add Cursor Down"] = "<C-Down>" }
    end,
  },
  {
    "uga-rosa/ccc.nvim",
    opts = {},
    keys = { { "<leader>cp", "<cmd>CccPick<cr>", desc = "Color Picker" } },
  },

  -- 12. Lualine (cycle color + harpoon slot)
  {
    "nvim-lualine/lualine.nvim",
    opts = function()
      local function harpoon_slot()
        local ok, harpoon = pcall(require, "harpoon")
        if not ok then
          return ""
        end
        local list = harpoon:list()
        if not list or not list.items then
          return ""
        end
        local current = vim.fn.expand("%:p")
        for i, item in ipairs(list.items) do
          if item and vim.fn.fnamemodify(item.value, ":p") == current then
            return "  " .. i
          end
        end
        return ""
      end

      return {
        options = {
          theme = "rose-pine",
          component_separators = { left = "", right = "" },
          section_separators = { left = "", right = "" },
          globalstatus = true,
        },
        sections = {
          lualine_a = {
            {
              "mode",
              color = function()
                return { bg = _G.lualine_cycle_color or "#cba6f7", fg = "#1e1e2e", gui = "bold" }
              end,
            },
          },
          lualine_b = { "branch", "diff", "diagnostics" },
          lualine_c = { { "filename", path = 1 }, harpoon_slot },
          lualine_x = { "encoding", "fileformat", "filetype" },
          lualine_y = { "progress" },
          lualine_z = { "location" },
        },
      }
    end,
  },

  -- 13. Bufferline (styled tabs)
  {
    "akinsho/bufferline.nvim",
    opts = {
      options = {
        separator_style = "slant",
      },
    },
  },

  -- 14. Headlines (markdown heading backgrounds)
  -- render-markdown (from the markdown extra) styles headings too; disable it so they don't double up
  { "MeanderingProgrammer/render-markdown.nvim", enabled = false },
  {
    "lukas-reineke/headlines.nvim",
    dependencies = "nvim-treesitter/nvim-treesitter",
    ft = { "markdown", "norg" },
    config = function()
      vim.api.nvim_set_hl(0, "Headline1", { bg = "#2a1a3e", fg = "#cba6f7", bold = true })
      vim.api.nvim_set_hl(0, "Headline2", { bg = "#1a2a3e", fg = "#89b4fa", bold = true })
      vim.api.nvim_set_hl(0, "Headline3", { bg = "#1a3e2a", fg = "#a6e3a1", bold = true })
      vim.api.nvim_set_hl(0, "CodeBlock", { bg = "#1e1e2e" })
      vim.api.nvim_set_hl(0, "Dash", { fg = "#f38ba8", bold = true })
      require("headlines").setup({
        markdown = {
          headline_highlights = { "Headline1", "Headline2", "Headline3" },
          codeblock_highlight = "CodeBlock",
          dash_highlight = "Dash",
          fat_headlines = true,
        },
      })
    end,
  },
}
