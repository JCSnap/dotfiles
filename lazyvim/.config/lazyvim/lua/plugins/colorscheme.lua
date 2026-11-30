return {
  -- add gruvbox
  { "ellisonleao/gruvbox.nvim" },

  -- add catppuccin  
  {
    "catppuccin/nvim",
    name = "catppuccin",
    priority = 1000,
  },

  -- Configure LazyVim to load colorscheme
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin",
    },
  },
}