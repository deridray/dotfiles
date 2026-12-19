return {
  {
    "mason-org/mason.nvim",
    cond = function() return vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/mason.nvim") == 1 end,
    cmd = "Mason",
    opts = {},
  },
  {
    "mason-org/mason-lspconfig.nvim",
    cond = function() return vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/mason-lspconfig.nvim") == 1 end,
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "mason-org/mason.nvim" },
    opts = {
      ensure_installed = { "lua_ls", "bashls", "jsonls", "yamlls", "html", "cssls", "ts_ls", "pyright", "ruff", "taplo", "terraformls", "ansiblels", "clangd", "rust_analyzer" },
      automatic_enable = true,
    },
    config = function(_, opts)
      require("mason").setup()
      require("mason-lspconfig").setup(opts)
      local capabilities = require("blink.cmp").get_lsp_capabilities()
      vim.lsp.config("*", { capabilities = capabilities })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    lazy = true,
    cond = function() return vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/nvim-lspconfig") == 1 end,
  },
}
