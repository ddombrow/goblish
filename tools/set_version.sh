#!/bin/sh
# Sets the version everywhere, and says which files have it: tools/set_version.sh 0.2.0
set -eu
cd "$(dirname "$0")/.."
# A file, and what sed has to do with it.
put() {
    sed "$2" "$1" > "$1.new"
    # Not mv, which would lose whether it can be run.
    cat "$1.new" > "$1"
    rm "$1.new"
    echo "$1"
}
for p in lang tasks loop; do put "$p/package.blood" "s/^    version: \".*\"/    version: \"$1\"/"; done
cd editors
json="s/\"version\": \"[0-9.]*\"/\"version\": \"$1\"/"
toml="s/^version = \".*\"/version = \"$1\"/"
put vscode/package.json "$json" | sed 's,^,editors/,'
# Its own are at the top, and the rest are those of what it needs.
put vscode/package-lock.json "1,10$json" | sed 's,^,editors/,'
put zed/extension.toml "$toml" | sed 's,^,editors/,'
put zed/Cargo.toml "$toml" | sed 's,^,editors/,'
put zed/Cargo.lock "/^name = \"zed_goblish\"/,/^version/$toml" | sed 's,^,editors/,'
put tree-sitter-goblish/tree-sitter.json "$json" | sed 's,^,editors/,'
IFS=. read -r major minor patch <<V
$1
V
put tree-sitter-goblish/src/parser.c "s/^\( *\.major_version = \)[0-9]*/\1$major/; s/^\( *\.minor_version = \)[0-9]*/\1$minor/; s/^\( *\.patch_version = \)[0-9]*/\1$patch/" | sed 's,^,editors/,'
