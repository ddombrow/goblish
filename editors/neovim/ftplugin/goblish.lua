vim.bo.commentstring = '// %s'
vim.bo.comments = '://'
vim.bo.expandtab = true
vim.bo.shiftwidth = 4
vim.bo.softtabstop = 4
vim.b.undo_ftplugin = (vim.b.undo_ftplugin and vim.b.undo_ftplugin .. ' | ' or '')
  .. 'setl cms< com< et< sw< sts< | lua pcall(vim.treesitter.stop)'
-- It fails if `install.sh` hasn't built the grammar, and then there are just no colours.
pcall(vim.treesitter.start)
