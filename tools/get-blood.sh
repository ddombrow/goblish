#!/bin/sh
# Downloads the Blood compiler this project is pinned to (about 140 MB) into .tools/blood.
set -eu
cd "$(dirname "$0")/.."
version=0.0.28
case "$(.tools/blood/blood --version 2>/dev/null || true)" in "blood $version "*) echo "Blood $version is already there"; exit 0 ;; esac

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) name=linux-x86_64 sum=6722f48ec0407017595c0539682077132385607710f1657e3766884a6483365b ;;
    Linux-aarch64) name=linux-arm64 sum=657610f36a2c0b04148a651f2f1308f58ef304e11f2991a4b7e0ad2207db1bce ;;
    Darwin-arm64) name=macos-arm64 sum=67037f4b13d6e8eacfd9f320dac2a02f9f6fe393263bed06d02ba281db2d9ee1 ;;
    *) echo "Blood $version isn't available for $(uname -s) on $(uname -m)" >&2; exit 1 ;;
esac

mkdir -p .tools
tmp=$(mktemp -d .tools/new.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
curl -fL --progress-bar -o "$tmp/blood.tar.gz" \
    "https://github.com/anomalyco/blood/releases/download/v$version/blood-$version-$name.tar.gz"
if command -v sha256sum >/dev/null; then got=$(sha256sum "$tmp/blood.tar.gz"); else got=$(shasum -a 256 "$tmp/blood.tar.gz"); fi
[ "${got%% *}" = "$sum" ] || { echo "the download doesn't match its checksum, so it wasn't used" >&2; exit 1; }

mkdir "$tmp/out"
tar -xzf "$tmp/blood.tar.gz" -C "$tmp/out"
found=$(find "$tmp/out" -maxdepth 2 -type f -name blood | head -n 1)
[ -n "$found" ] || { echo "there is no compiler in the download" >&2; exit 1; }
# An older one goes. If it's a link, only the link does.
rm -rf .tools/blood
mv "$(dirname "$found")" .tools/blood
echo "Blood $version is in .tools/blood"
