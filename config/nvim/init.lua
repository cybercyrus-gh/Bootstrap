vim.g.mapleader = " "
vim.g.maplocalleader = " "

vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.mouse = "a"
vim.opt.clipboard = "unnamedplus"
vim.opt.breakindent = true
vim.opt.undofile = true
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.signcolumn = "yes"
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.termguicolors = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 2

vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")
vim.keymap.set("n", "<leader>w", "<cmd>write<CR>", { desc = "Write file" })
vim.keymap.set("n", "<leader>q", "<cmd>quit<CR>", { desc = "Quit window" })

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.notify(
    "lazy.nvim is missing; run bin/install-editors.sh",
    vim.log.levels.WARN
  )
  return
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  {
    "nvim-lua/plenary.nvim",
    commit = "74b06c6c75e4eeb3108ec01852001636d85a932b",
    lazy = true,
  },
  {
    "nvim-telescope/telescope.nvim",
    commit = "427b576c16792edad01a92b89721d923c19ad60f",
    dependencies = { "nvim-lua/plenary.nvim" },
    keys = {
      { "<leader>ff", "<cmd>Telescope find_files<CR>", desc = "Find files" },
      { "<leader>fg", "<cmd>Telescope live_grep<CR>", desc = "Live grep" },
      { "<leader>fb", "<cmd>Telescope buffers<CR>", desc = "Buffers" },
    },
  },
  {
    "nvim-treesitter/nvim-treesitter",
    commit = "a03c6283b079df3ec55705d4702d515ab2072267",
  },
  {
    "neovim/nvim-lspconfig",
    commit = "d592c1e6ad9a0a01b3d5ed3f0345d68407167181",
  },
  {
    "stevearc/conform.nvim",
    commit = "619363c30309d29ffa631e67c8183f2a72caa373",
    opts = {
      format_on_save = {
        timeout_ms = 1000,
        lsp_format = "fallback",
      },
      formatters_by_ft = {
        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        json = { "prettier" },
        lua = { "stylua" },
        python = { "ruff_format" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },
      },
    },
  },
  {
    "lewis6991/gitsigns.nvim",
    commit = "31d6fb2d618bca1482b9f274751ead5f03461408",
    opts = {},
  },
  {
    "folke/which-key.nvim",
    commit = "3aab2147e74890957785941f0c1ad87d0a44c15a",
    event = "VeryLazy",
    opts = {},
  },
}, {
  change_detection = { notify = false },
  checker = { enabled = false },
})
