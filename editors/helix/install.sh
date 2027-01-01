#!/bin/sh
# Builds the grammar for Helix and puts it and its queries where Helix looks, which takes a C compiler. Run it again after an update.
# It changes none of your settings.
set -eu
grammar=$(cd "$(dirname "$0")/../tree-sitter-goblish" && pwd)
config=${XDG_CONFIG_HOME:-$HOME/.config}/helix
mkdir -p "$config/runtime/grammars" "$config/runtime/queries/goblish"
# First to another name, as a Helix that's running may have the old one open.
"${CC:-cc}" -shared -fPIC -O2 -I "$grammar/src" "$grammar/src/parser.c" "$grammar/src/scanner.c" -o "$config/runtime/grammars/goblish.so.new"
mv "$config/runtime/grammars/goblish.so.new" "$config/runtime/grammars/goblish.so"
cp "$grammar"/queries/*.scm "$config/runtime/queries/goblish/"
echo "the grammar and its queries are in $config/runtime"
if ! grep -qs 'name = "goblish"' "$config/languages.toml"; then
    echo "now add what's in $(cd "$(dirname "$0")" && pwd)/languages.toml to $config/languages.toml"
fi
