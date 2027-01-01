#!/bin/sh
# What can be checked of the extensions for editors with what's installed here. None of it downloads anything.
set -eu
cd "$(dirname "$0")/../editors"
app=${VSCODE_APP:-/usr/share/code}
if command -v tree-sitter > /dev/null && [ -x "$app/code" ]; then
    ELECTRON_RUN_AS_NODE=1 "$app/code" vscode/test/colours.js "$app/resources/app"
else echo "no tree-sitter or VS Code here, so its colours are left out"; fi
if command -v cargo > /dev/null && rustc --print target-libdir --target wasm32-wasip2 2> /dev/null | xargs test -d \
    && (cd zed && cargo metadata --offline --locked --format-version 1 > /dev/null 2>&1); then
    (cd zed && cargo check -q --offline --locked --target wasm32-wasip2) && echo "ok: the extension for Zed"
else echo "no Rust for wasm32-wasip2 here, or not what the extension for Zed needs, so that's left out"; fi
