#!/bin/sh
# Builds the grammar for Neovim, which takes a C compiler, and links this folder to where Neovim looks for plugins. Run it again after an
# update. With `--build` it only builds, for those who have a plugin manager.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
src=$here/../tree-sitter-goblish/src
mkdir -p "$here/parser"
"${CC:-cc}" -shared -fPIC -O2 -I "$src" "$src/parser.c" "$src/scanner.c" -o "$here/parser/goblish.so.new"
mv "$here/parser/goblish.so.new" "$here/parser/goblish.so"
[ "${1:-}" != --build ] || exit 0
pack=${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/goblish/start
mkdir -p "$pack"
if [ -e "$pack/goblish" ] && [ ! -L "$pack/goblish" ]; then echo "$pack/goblish is there already, and isn't a link" >&2; exit 1; fi
ln -sfn "$here" "$pack/goblish"
echo "$pack/goblish is a link to $here"
