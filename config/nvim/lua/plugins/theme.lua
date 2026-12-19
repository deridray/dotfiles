-- Matugen owns colors.lua and the SIGUSR1 reload contract. Keep this plugin
-- solely as the small base16 adapter needed by that generated file.
return {
  {
    "echasnovski/mini.base16",
    lazy = false,
    priority = 1000,
    config = function()
      local path = vim.fn.stdpath("config") .. "/colors.lua"
      local fallback = {
        base00 = "#1e1e2e", base01 = "#181825", base02 = "#313244", base03 = "#45475a",
        base04 = "#585b70", base05 = "#cdd6f4", base06 = "#f5e0dc", base07 = "#b4befe",
        base08 = "#f38ba8", base09 = "#fab387", base0A = "#f9e2af", base0B = "#a6e3a1",
        base0C = "#94e2d5", base0D = "#89b4fa", base0E = "#cba6f7", base0F = "#f2cdcd",
      }
      local function load()
        local ok = false
        if vim.uv.fs_stat(path) then ok = pcall(dofile, path) end
        if not ok then require("base16-colorscheme").setup(fallback) end
        for _, group in ipairs({
          "Normal", "NormalNC", "EndOfBuffer", "SignColumn", "FoldColumn",
          "LineNr", "CursorLineNr", "Folded", "NonText", "WinSeparator",
          "StatusLine", "StatusLineNC", "NeoTreeNormal", "NeoTreeNormalNC",
        }) do
          local hl = vim.api.nvim_get_hl(0, { name = group, link = false })
          hl.bg = "NONE"
          vim.api.nvim_set_hl(0, group, hl)
        end
        vim.api.nvim_set_hl(0, "Comment", { italic = true })
      end
      load()
      vim.api.nvim_create_autocmd("Signal", {
        pattern = "SIGUSR1",
        callback = function() vim.schedule(load) end,
      })
    end,
  },
}
