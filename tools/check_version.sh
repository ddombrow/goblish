#!/bin/sh
# Whether the packages and the extensions for editors all have this version: tools/check_version.sh 0.2.0
set -eu
cd "$(dirname "$0")/.."
has() { grep -qFx "$2" "$1" || { echo "$1 isn't $version" >&2; exit 1; }; }
version=$1
for p in lang tasks loop; do has "$p/package.blood" "    version: \"$1\""; done
has editors/vscode/package.json "  \"version\": \"$1\","
has editors/zed/extension.toml "version = \"$1\""
has editors/zed/Cargo.toml "version = \"$1\""
for f in vscode/package-lock.json tree-sitter-goblish/tree-sitter.json; do grep -qF "\"version\": \"$1\"" "editors/$f" || { echo "editors/$f isn't $1" >&2; exit 1; }; done
grep -A1 '^name = "zed_goblish"' editors/zed/Cargo.lock | grep -qFx "version = \"$1\"" || { echo "editors/zed/Cargo.lock isn't $1" >&2; exit 1; }
[ "$(sed -n 's/^ *\.[a-z]*_version = \([0-9][0-9]*\),$/\1/p' editors/tree-sitter-goblish/src/parser.c | paste -sd. -)" = "$1" ] || { echo "editors/tree-sitter-goblish/src/parser.c isn't $1" >&2; exit 1; }
