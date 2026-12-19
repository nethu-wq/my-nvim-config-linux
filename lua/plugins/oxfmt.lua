return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        oxfmt = {
          filetypes = {
            "javascript",
            "javascriptreact",
            "typescript",
            "typescriptreact",
            "toml",
            "json",
            "jsonc",
            "json5",
            "yaml",
            "vue",
            "handlebars",
            "css",
            "scss",
            "less",
            "graphql",
            "markdown",
            "svelte",
          },
        },
      },
    },
  },
}
