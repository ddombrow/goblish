#!/bin/sh
# Everything that has to be right.
set -eu
cd "$(dirname "$0")/.."
./blood check
./blood lint
./blood test
./blood test --release --skip-tag vm
(cd examples/web && ./blood test -k web.)
(cd examples/server && ./blood lint && ./blood test -k server.)
(cd examples/panel && ./blood lint && ./blood test -k panel.)
(cd examples/store && ./blood lint && ./blood test -k store.)
(cd examples/migrate && ./blood lint && ./blood test -k migrate.)
(cd examples/play && ./blood lint && ./blood test -k play.)
if command -v tree-sitter > /dev/null; then tools/check_grammar.sh; else echo "no tree-sitter here, so the grammar for editors is left out"; fi
tools/check_editors.sh
