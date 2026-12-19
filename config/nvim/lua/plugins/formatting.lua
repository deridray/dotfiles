return {
  {
    "stevearc/conform.nvim",
    cmd = { "ConformInfo" },
    keys = { { "<leader>f", function() require("conform").format({ async = true, lsp_format = "fallback" }) end, desc = "Format buffer" } },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },
        python = { "ruff_format" },
        javascript = { "prettier" }, javascriptreact = { "prettier" },
        typescript = { "prettier" }, typescriptreact = { "prettier" },
        json = { "prettier" }, jsonc = { "prettier" }, css = { "prettier" }, scss = { "prettier" }, html = { "prettier" }, markdown = { "prettier" }, yaml = { "prettier" },
        sh = { "shfmt" }, bash = { "shfmt" },
        toml = { "taplo" },
      },
      format_on_save = function(bufnr)
        if vim.b[bufnr].disable_autoformat then return end
        return { timeout_ms = 1200, lsp_format = "fallback" }
      end,
    },
  },
}
