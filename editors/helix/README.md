# Goblish for Helix

Colours, indenting, text objects, and all that `goblish lsp` answers: mistakes while typing, types, definitions, completion, new names and
formatting with `:format`. Helix has to find the `goblish` command in `PATH`, or where `command` in `languages.toml` says.

1. `./install.sh` builds the grammar, which takes a C compiler, and puts it and its queries into `~/.config/helix/runtime`. Run it again
   after an update.
2. Add what's in [`languages.toml`](languages.toml) here to `~/.config/helix/languages.toml`.

`hx --health goblish` says if all is there. To format when saving, set `auto-format = true`. Tried with Helix 25.07.
