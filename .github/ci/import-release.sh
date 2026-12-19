#!/bin/bash
# Fetch the .debs of the latest GitHub Release of each entry in
# .github/ci/imports, for publish-pages.sh.
#
#   import-release.sh <artifacts-dir> [<owner/repo>]
#
# For each entry (or only <owner/repo>) the *.deb assets of the latest release
# are downloaded into <artifacts-dir>/<package>__<dist>/, unless the pool on
# gh-pages already holds exactly those files (same name and size, read from
# the Packages indexes of gh-pages without fetching the pool).
# Prints and, under GitHub Actions, outputs publish=true|false.
#
# Env: GH_TOKEN                     for gh (reading public releases)
#      IMPORTS                      list file (default .github/ci/imports)
#      PAGES_REMOTE / PAGES_BRANCH  where gh-pages is read from (tests)
set -euo pipefail
OUT=$(realpath -m "$1"); ONLY=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
LIST=${IMPORTS:-$HERE/imports}
REPO=${GITHUB_REPOSITORY:-ddimension/debian_repository}
REMOTE=${PAGES_REMOTE:-https://github.com/$REPO.git}
BRANCH=${PAGES_BRANCH:-gh-pages}

WORK=$(mktemp -d); trap 'rm -rf "$WORK"' EXIT
# published: "<dist> <file name> <size>" of every .deb in the pool
: > "$WORK/published"
if git clone -q --depth 1 --filter=blob:none --no-checkout --branch "$BRANCH" \
	"$REMOTE" "$WORK/site" 2>/dev/null; then
	git -C "$WORK/site" ls-tree -r --name-only HEAD dists \
		| grep '/binary-[^/]*/Packages$' \
		| while read -r p; do git -C "$WORK/site" show "HEAD:$p"; echo; done \
		| awk '/^Filename:/{f=$2} /^Size:/{s=$2}
		       /^$/{ if (f != "") { n = split(f, a, "/"); print a[2], a[n], s }; f = s = "" }' \
		| sort -u > "$WORK/published"
fi

publish=false
while read -r repo dist pkg _ <&3; do
	case $repo in ''|\#*) continue ;; esac
	[ -z "$ONLY" ] || [ "$repo" = "$ONLY" ] || continue
	tag=$(gh release view -R "$repo" --json tagName -q .tagName)
	gh release view -R "$repo" "$tag" --json assets \
		-q '.assets[] | select(.name | endswith(".deb")) | "\(.name) \(.size)"' \
		| sort > "$WORK/want"
	if [ ! -s "$WORK/want" ]; then
		echo "$repo $tag: no .deb assets, skipped"; continue
	fi
	if ! sed "s/^/$dist /" "$WORK/want" | grep -vxFf "$WORK/published" >/dev/null; then
		echo "$repo $tag: already published"; continue
	fi
	dir="$OUT/${pkg}__$dist"
	rm -rf "$dir"; mkdir -p "$dir"
	gh release download "$tag" -R "$repo" -p '*.deb' -D "$dir"
	echo "$repo $tag -> ${dir#"$OUT"/}:"; ls -l "$dir"
	publish=true
done 3< "$LIST"

echo "publish=$publish"
[ -z "${GITHUB_OUTPUT:-}" ] || echo "publish=$publish" >> "$GITHUB_OUTPUT"
