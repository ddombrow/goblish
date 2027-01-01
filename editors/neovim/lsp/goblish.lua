-- Another path: vim.lsp.config('goblish', { cmd = { '/path/to/goblish', 'lsp' } })
return {
  cmd = { 'goblish', 'lsp' },
  filetypes = { 'goblish' },
  root_markers = { 'goblish.api', '.git' },
}
