#!/bin/sh
# Whether the grammar for editors is up to date, passes its tests, and takes all scripts here.
set -eu
cd "$(dirname "$0")/../editors/tree-sitter-goblish"
here=$PWD
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r grammar.js tree-sitter.json src "$tmp"
# Another version of tree-sitter can write it differently, so this only looks at the rules.
(cd "$tmp" && tree-sitter generate)
cmp "$tmp/src/grammar.json" src/grammar.json || { echo "run tree-sitter generate in editors/tree-sitter-goblish" >&2; exit 1; }
tree-sitter test > "$tmp/tests" 2>&1 || { cat "$tmp/tests" >&2; exit 1; }
for q in queries/*.scm ../zed/languages/goblish/*.scm ../neovim/queries/goblish/*.scm; do tree-sitter query -q "$q" "$here/../../examples/tour.goblish" > "$tmp/query" 2>&1 || { cat "$tmp/query" >&2; exit 1; }; done
find ../../examples -name .blood -prune -o -name '*.goblish' -print > "$tmp/scripts"
tree-sitter parse -q --paths "$tmp/scripts" > "$tmp/trees" 2>&1 || { cat "$tmp/trees" >&2; exit 1; }
# Zed gets the grammar from GitHub, as of this commit.
rev=$(sed -n 's/^rev = "\(.*\)"/\1/p' ../zed/extension.toml)
# A clone without all history may not have it.
! git cat-file -e "$rev^{commit}" 2> /dev/null || git diff --quiet "$rev" -- grammar.js src/scanner.c src/grammar.json || echo "note: editors/zed/extension.toml has an older grammar than this; once this is on GitHub, set its rev"
echo "ok: the grammar takes $(wc -l < "$tmp/scripts" | tr -d ' ') scripts"
