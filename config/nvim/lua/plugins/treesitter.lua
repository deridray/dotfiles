return {
  {
    "nvim-treesitter/nvim-treesitter",
    cond = function() return vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/nvim-treesitter") == 1 end,
    build = ":TSUpdate",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      ensure_installed = { "bash", "c", "cpp", "css", "html", "javascript", "json", "lua", "markdown", "markdown_inline", "python", "query", "rust", "toml", "tsx", "typescript", "vim", "vimdoc", "yaml" },
    },
    config = function(_, opts)
      require("nvim-treesitter").install(opts.ensure_installed)
      vim.api.nvim_create_autocmd("FileType", {
        group = vim.api.nvim_create_augroup("user_treesitter", { clear = true }),
        callback = function(args)
          pcall(vim.treesitter.start, args.buf)
        end,
      })
    end,
  },
}
