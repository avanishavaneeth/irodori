return {
  {
    "mbbill/undotree",
    keys = {
      {
        "<leader>u",
        "<cmd>UndotreeToggle<cr>",
        desc = "Toggle UndoTree",
      },
    },
    init = function()
      vim.opt.undofile = true
      vim.opt.undodir = vim.fn.stdpath("data") .. "/undodir"
    end,
  },
}
