# Goblish for VS Code

Colours, mistakes while typing, types, definitions, completion and new names for [Goblish](https://github.com/ddombrow/goblish) scripts.
All but the colours come from `goblish lsp`, so VS Code has to find the `goblish` command: in `PATH`, or where the setting `goblish.path`
says. That's a setting of yours and not of a project, as it's a program that gets started.

It isn't in the shop. To install it from here, with Node:

```sh
npm ci --ignore-scripts
npx @vscode/vsce package
code --install-extension goblish-0.5.0.vsix
```

To only try it: `npm ci --ignore-scripts`, and then `code --extensionDevelopmentPath="$PWD" ../../examples`.

`test/run.sh PATH_OF_GOBLISH` tries it in VS Code without a window. `test/colours.js` compares its colours with the tree-sitter grammar.
