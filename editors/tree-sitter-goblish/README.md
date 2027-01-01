# tree-sitter-goblish

The grammar of [Goblish](../../README.md) for [tree-sitter](https://tree-sitter.github.io), for colours and for moving around in scripts.
`queries/` has the names that Helix uses.

- `grammar.js` says what there is, and `src/scanner.c` what goes by columns, by the same rules as `lang/src/parser.blood`.
- All else in `src/` is made by `tree-sitter generate`. It's checked in because editors build the grammar from it.
- While something is being written, most of it still has a tree: what's missing counts as there when the next definition starts. So no
  `ERROR` doesn't mean that a script is right. That's what `goblish check` and `goblish lsp` are for.
- Two things differ from Goblish's own parser, both for code that's hard to read anyway. An `else` on a line below
  `if a then if b then c` is taken for that of the inner `if`. And once a
  block has ended, a line further left than it can't go on with more arguments.

After a change, `tree-sitter generate`, and then `tools/check_grammar.sh`, which `tools/check.sh` also runs if `tree-sitter` is there.
