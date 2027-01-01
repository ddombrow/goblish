# Goblish for Zed

Colours, mistakes while typing, types, definitions, completion and new names for [Goblish](https://github.com/ddombrow/goblish) scripts.
All but the colours come from `goblish lsp`, so Zed has to find the `goblish` command: in `PATH`, or where its settings say:

```json
{ "lsp": { "goblish": { "binary": { "path": "/path/to/goblish" } } } }
```

It isn't in the shop. To install it from here, have Rust from rustup, run `zed: install dev extension` in Zed's command palette, and choose
this folder. Zed then builds it, and gets the grammar from GitHub at the commit that `extension.toml` says.
