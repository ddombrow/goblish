-- Neovim 0.11 is the first that starts servers by itself. Older ones only get indenting, and colours if the grammar is built.
if vim.lsp.enable then
  vim.lsp.enable('goblish')
end
