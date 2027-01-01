#!/bin/sh
# Tries the extension in VS Code, with a profile of its own and no window:  test/run.sh PATH_OF_GOBLISH
# The `code` command doesn't wait for it, so this starts the program itself, or $VSCODE.
set -eu
here=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/scripts" "$tmp/user/User"
printf '// Twice as much.\nlet twice x = x * 2\n' > "$tmp/scripts/tools.goblish"
printf 'import Tools\nlet a = ("é𝄞", nix, Tools.twice 2)\n' > "$tmp/scripts/main.goblish"
printf '{ "goblish.path": "%s", "telemetry.telemetryLevel": "off", "update.mode": "none" }\n' "$1" > "$tmp/user/User/settings.json"
GOBLISH_TEST="$tmp/scripts" timeout 60 "${VSCODE:-/usr/share/code/code}" --ozone-platform=headless --disable-gpu --user-data-dir "$tmp/user" --extensions-dir "$tmp/extensions" \
    --disable-workspace-trust --skip-welcome --skip-release-notes --extensionDevelopmentPath="$here" --extensionTestsPath="$here/test/session.js" "$tmp/scripts" > "$tmp/out" 2>&1 || { tail -40 "$tmp/out" >&2; exit 1; }
grep 'goblish: ' "$tmp/out"
