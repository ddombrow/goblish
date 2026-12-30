#!/bin/sh
# Everything that has to be right.
set -eu
cd "$(dirname "$0")/.."
./blood check
./blood lint
./blood test
./blood test --release
(cd examples/web && ./blood test -k web.)
