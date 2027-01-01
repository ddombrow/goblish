#!/bin/sh
# Downloads the Blood compiler this project is pinned to (about 140 MB) into .tools/blood.
set -eu
cd "$(dirname "$0")/.."
version=0.0.30
case "$(.tools/blood/blood --version 2>/dev/null || true)" in "blood $version "*) echo "Blood $version is already there"; exit 0 ;; esac

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) name=linux-x86_64 sum=634709a5df3dcea0b6922ad6d48c426cfe92987f1457c4a13e678ab4915cf1ab ;;
    Linux-aarch64) name=linux-arm64 sum=db755c912a1de54152ba1cb7bebcc0cf7266356416df4f29e650df3bae96a387 ;;
    Darwin-arm64) name=macos-arm64 sum=302e8fa1c7cdf15822870f8c4577eb7fd1f4796f06beedba6f545f2ac55007ed ;;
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
