#!/bin/sh
# Whether all packages have this version: tools/check_version.sh 0.2.0
set -eu
cd "$(dirname "$0")/.."
for p in lang tasks loop; do
    grep -qFx "    version: \"$1\"" "$p/package.blood" || { echo "$p/package.blood isn't $1" >&2; exit 1; }
done
