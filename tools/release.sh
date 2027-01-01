#!/bin/sh
# Makes a version: sets it in the packages, tries everything, and pushes the commit and its tag. GitHub then tries it all again
# and makes the release, with what CHANGELOG.md says about it.
#
#     tools/release.sh 0.2.0            write the "## 0.2.0" part of CHANGELOG.md first, and commit all else
#     tools/release.sh 0.2.0 --dry      everything but the commit, the tag and the push
#
# A version never changes once it's pushed: projects have its hash in their package.lock. What's wrong is fixed in the next one.
set -eu
cd "$(dirname "$0")/.."
version=${1:-} dry=${2:-}
stop() { echo "$*" >&2; exit 1; }
echo "$version" | grep -qE '^[0-9]+\.[0-9]+\.[0-9]+$' || stop "usage: tools/release.sh X.Y.Z [--dry]"
tag=v$version

[ "$(git branch --show-current)" = master ] || stop "this isn't master"
[ -z "$(git status --porcelain | grep -v '^.. CHANGELOG.md$')" ] || stop "there are changes besides CHANGELOG.md that aren't committed"
git fetch -q --tags origin
[ -z "$(git rev-list HEAD..origin/master)" ] || stop "GitHub has commits that aren't here"
! git rev-parse -q --verify "refs/tags/$tag" >/dev/null || stop "$tag is already there"
[ -n "$(tools/notes.sh "$version")" ] || stop "CHANGELOG.md says nothing about $version"

# Nothing here had changes, so this only takes back what's done below.
trap 'git checkout -q -- lang/package.blood tasks/package.blood loop/package.blood' EXIT
for p in lang tasks loop; do
    sed "s/^    version: \".*\"/    version: \"$version\"/" "$p/package.blood" > "$p/package.blood.new"
    mv "$p/package.blood.new" "$p/package.blood"
done
tools/check_version.sh "$version"
tools/check.sh
tools/check_pin.sh
[ "$dry" != --dry ] || { git diff --stat; echo "$tag would be next"; exit; }

git add CHANGELOG.md lang/package.blood tasks/package.blood loop/package.blood
git diff --cached --quiet || git commit -qm "Goblish $version"
trap - EXIT
git tag -a "$tag" -m "Goblish $version"
git push --atomic origin master "$tag"
echo "$tag is on its way: https://github.com/ddombrow/goblish/actions"
