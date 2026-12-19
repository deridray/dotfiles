return {
  {
    "nvim-lualine/lualine.nvim",
    cond = function() return vim.fn.isdirectory(vim.fn.stdpath("data") .. "/lazy/lualine.nvim") == 1 end,
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-tree/nvim-web-devicons" },
    opts = {
      options = {
        theme = "auto",
        globalstatus = true,
        section_separators = { left = "", right = "" },
        component_separators = { left = "│", right = "│" },
        disabled_filetypes = { statusline = { "neo-tree" }, winbar = {} },
      },
      sections = {
        lualine_a = { { "mode", separator = { left = "", right = "" }, padding = { left = 1, right = 1 } }, },
        lualine_b = { { "branch", icon = "" }, "diff", "diagnostics" },
        lualine_c = { { "filename", path = 1, symbols = { modified = " ●", readonly = " ", unnamed = "[No Name]" } } },
        lualine_x = { "encoding", "fileformat" },
        lualine_y = { { "filetype", icon_only = false } },
        lualine_z = { { "location", separator = { left = "", right = "" } }, "progress" },
      },
      extensions = { "neo-tree", "lazy", "quickfix" },
    },
    config = function(_, opts)
      require("lualine").setup(opts)
      for _, mode in ipairs({ "normal", "insert", "visual", "replace", "command", "inactive", "terminal" }) do
        for _, section in ipairs({ "a", "b", "c", "x", "y", "z" }) do
          local name = "lualine_" .. section .. "_" .. mode
          local hl = vim.api.nvim_get_hl(0, { name = name, link = false })
          if next(hl) then
            hl.bg = "NONE"
            vim.api.nvim_set_hl(0, name, hl)
          end
        end
      end
    end,
  },
}
