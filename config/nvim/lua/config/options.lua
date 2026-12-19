local o = vim.opt
o.number = true
o.relativenumber = true
o.mouse = "a"
o.termguicolors = true
o.signcolumn = "yes"
o.cursorline = true
o.laststatus = 3
o.showmode = false
o.cmdheight = 1
o.winborder = "rounded"
o.fillchars = { eob = " ", fold = " ", foldopen = "▾", foldclose = "▸", foldsep = "│" }
o.winblend = 0
o.pumblend = 10
o.pumheight = 12
o.wrap = false
o.scrolloff = 6
o.sidescrolloff = 8
o.timeoutlen = 400
o.completeopt = { "menu", "menuone", "noselect" }
o.splitright = true
o.splitbelow = true
o.ignorecase = true
o.smartcase = true
o.inccommand = "split"
o.undofile = true
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.list = true
o.listchars = { tab = "▸ ", trail = "·", nbsp = "␣" }
o.clipboard = "unnamedplus"
o.updatetime = 250
o.shortmess:append("c")
o.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals" }
-- Keep a useful editor bar visible even before optional UI plugins are installed.
o.statusline = table.concat({
  " %{%toupper(mode())%} ",
  "%f%{&modified ? ' ●' : ''}%{&readonly ? ' ' : ''}",
  "%=",
  "%{get(b:, 'gitsigns_head', '') !=# '' ? ' ' . get(b:, 'gitsigns_head', '') . '  ' : ''}",
  "%{&filetype !=# '' ? &filetype : 'text'}  ",
  "%l:%c  %P ",
}, "")

vim.diagnostic.config({
  severity_sort = true,
  float = { border = "rounded", source = "if_many" },
  signs = true,
  underline = true,
  update_in_insert = false,
  virtual_text = { spacing = 2, source = "if_many", prefix = "●" },
})
