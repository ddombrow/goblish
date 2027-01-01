# Goblish for Neovim

Colours, indenting, and all that `goblish lsp` answers: mistakes while typing, types, definitions, completion, new names and formatting.
It takes Neovim 0.11 or later, and no other plugins.

`./install.sh` builds the grammar, which takes a C compiler, and links this folder to where Neovim looks for plugins. Run it again after an
update. With a plugin manager, give it this folder, and `./install.sh --build` as what to do after an update.

Neovim has to find the `goblish` command in `PATH`. If it's elsewhere, say so in your `init.lua`:

```lua
vim.lsp.config('goblish', { cmd = { '/path/to/goblish', 'lsp' } })
```

To format when saving:

```lua
vim.api.nvim_create_autocmd('BufWritePre', { pattern = '*.goblish', callback = function() vim.lsp.buf.format() end })
```

`queries/goblish/textobjects.scm` is for those who have `nvim-treesitter-textobjects`. `test/run.sh PATH_OF_GOBLISH` tries all of it in a
Neovim with folders of its own.
