#!/bin/sh
# Downloads the Blood compiler this project is pinned to (about 140 MB) into .tools/blood.
set -eu
cd "$(dirname "$0")/.."
version=0.0.25
[ ! -e .tools/blood/blood ] || { echo ".tools/blood is already there"; exit 0; }

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) name=linux-x86_64 sum=0c5e90877eda2a174500dbe02f37b35b0c5e771a7e60919b3eb42cb517fd7e84 ;;
    Linux-aarch64) name=linux-arm64 sum=68a0dd09f4386ee8a39c4120857e015fc94afa1830ca98341bb7a0fb294b2249 ;;
    Darwin-arm64) name=macos-arm64 sum=d480f13c805a11a829297fd5dcc9cb0cef71fbcbbacae87725dd3edaabdbe566 ;;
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
mv "$(dirname "$found")" .tools/blood
echo "Blood $version is in .tools/blood"
