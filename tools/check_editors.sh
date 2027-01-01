#!/bin/sh
# What can be checked of the extensions for editors with what's installed here. None of it downloads anything.
set -eu
cd "$(dirname "$0")/../editors"
app=${VSCODE_APP:-/usr/share/code}
if command -v tree-sitter > /dev/null && [ -x "$app/code" ]; then
    ELECTRON_RUN_AS_NODE=1 "$app/code" vscode/test/colours.js "$app/resources/app"
else echo "no tree-sitter or VS Code here, so its colours are left out"; fi
rust=$(rustc --print target-libdir --target wasm32-wasip2 2> /dev/null || true)
if command -v cargo > /dev/null && [ -n "$rust" ] && [ -d "$rust" ] \
    && (cd zed && cargo metadata --offline --locked --format-version 1 > /dev/null 2>&1); then
    (cd zed && cargo check -q --offline --locked --target wasm32-wasip2) && echo "ok: the extension for Zed"
else echo "no Rust for wasm32-wasip2 here, or not what the extension for Zed needs, so that's left out"; fi
if command -v nvim > /dev/null && command -v cc > /dev/null; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    (cd .. && ./blood build goblish_cli.main --release -o "$tmp/goblish" > "$tmp/out" 2>&1) || { cat "$tmp/out" >&2; exit 1; }
    neovim/test/run.sh "$tmp/goblish" && echo "ok: the setup for Neovim"
else echo "no Neovim or C compiler here, so its setup is left out"; fi
if command -v hx > /dev/null && command -v cc > /dev/null; then
    conf=$(mktemp -d)
    trap 'rm -rf "${tmp:-$conf}" "$conf"' EXIT
    XDG_CONFIG_HOME=$conf helix/install.sh > /dev/null
    cp helix/languages.toml "$conf/helix/"
    # Helix only says whether there's a grammar and queries, and what's wrong with `languages.toml`.
    XDG_CONFIG_HOME=$conf XDG_CACHE_HOME=$conf hx --health goblish > "$conf/out" 2>&1 || { cat "$conf/out" >&2; exit 1; }
    [ "$(grep -cE '(parser|queries): .*✓' "$conf/out")" = 4 ] || { cat "$conf/out" >&2; exit 1; }
    echo "ok: the setup for Helix"
else echo "no Helix or C compiler here, so its setup is left out"; fi
