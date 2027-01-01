#!/bin/sh
# Installs the plugin for a Neovim with folders of its own, and tries it there:  test/run.sh PATH_OF_GOBLISH
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/bin" "$tmp/scripts"
ln -s "$(cd "$(dirname "$1")" && pwd)/$(basename "$1")" "$tmp/bin/goblish"
export XDG_CONFIG_HOME="$tmp/config" XDG_DATA_HOME="$tmp/data" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/cache" PATH="$tmp/bin:$PATH"
"$here/install.sh" > /dev/null
printf '// Twice as much.\nlet twice x = x * 2\n' > "$tmp/scripts/tools.goblish"
printf 'import Tools\nlet a = ("é𝄞", nix, Tools.twice 2)\nlet f x = x\n' > "$tmp/scripts/main.goblish"
cd "$tmp/scripts"
timeout 60 nvim --headless -c "luafile $here/test/session.lua"
