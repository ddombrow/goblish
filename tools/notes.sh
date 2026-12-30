#!/bin/sh
# What CHANGELOG.md says about a version: tools/notes.sh 0.2.0
set -eu
cd "$(dirname "$0")/.."
awk -v want="## $1" '/^## / { on = $0 == want; next } on' CHANGELOG.md | sed '/./,$!d'
