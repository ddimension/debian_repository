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
# Options (4th column, comma separated):
#   prerelease  "latest" includes pre-releases (newest non-draft release)
#   bundle      the release carries one asset <package>__<dist>.tar with the
#               directory <package>__<dist>/ holding .deb, .dsc and tarballs
#               (source package included, e.g. ddimension/asterisk-debian);
#               it is downloaded and compared after unpacking
# A release that has a SHA256SUMS asset must list every .deb with a matching
# checksum, otherwise the import fails.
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
while read -r repo dist pkg opts _ <&3; do
	case $repo in ''|\#*) continue ;; esac
	[ -z "$ONLY" ] || [ "$repo" = "$ONLY" ] || continue
	case ",${opts:-}," in
	*,prerelease,*) tag=$(gh release list -R "$repo" --exclude-drafts --limit 1 --json tagName -q '.[0].tagName') ;;
	*) tag=$(gh release view -R "$repo" --json tagName -q .tagName) ;;
	esac
	[ -n "$tag" ] || { echo "$repo: no release found" >&2; exit 1; }
	case ",${opts:-}," in
	*,bundle,*)
		rm -rf "$WORK/bundle"; mkdir -p "$WORK/bundle"
		gh release download "$tag" -R "$repo" -p "${pkg}__$dist.tar" -D "$WORK/bundle"
		[ -f "$WORK/bundle/${pkg}__$dist.tar" ] || { echo "$repo $tag: no ${pkg}__$dist.tar asset" >&2; exit 1; }
		tar -xf "$WORK/bundle/${pkg}__$dist.tar" -C "$WORK/bundle"
		[ -d "$WORK/bundle/${pkg}__$dist" ] || { echo "$repo $tag: ${pkg}__$dist.tar has no ${pkg}__$dist/" >&2; exit 1; }
		find "$WORK/bundle/${pkg}__$dist" -maxdepth 1 -name '*.deb' -printf '%f %s\n' | sort > "$WORK/want"
		;;
	*)
		gh release view -R "$repo" "$tag" --json assets \
			-q '.assets[] | select(.name | endswith(".deb")) | "\(.name) \(.size)"' \
			| sort > "$WORK/want"
		;;
	esac
	if [ ! -s "$WORK/want" ]; then
		echo "$repo $tag: no .deb assets, skipped"; continue
	fi
	if ! sed "s/^/$dist /" "$WORK/want" | grep -vxFf "$WORK/published" >/dev/null; then
		echo "$repo $tag: already published"; continue
	fi
	dir="$OUT/${pkg}__$dist"
	rm -rf "$dir"; mkdir -p "$dir"
	case ",${opts:-}," in
	*,bundle,*) mv "$WORK/bundle/${pkg}__$dist"/* "$dir/" ;;
	*) gh release download "$tag" -R "$repo" -p '*.deb' -D "$dir" ;;
	esac
	if gh release view -R "$repo" "$tag" --json assets -q '.assets[].name' | grep -qx SHA256SUMS; then
		gh release download "$tag" -R "$repo" -p SHA256SUMS -O "$WORK/SHA256SUMS" --clobber
		for f in "$dir"/*.deb; do
			sum=$(awk -v n="${f##*/}" '{ sub(/^\.\//, "", $2) } $2 == n { print $1; exit }' "$WORK/SHA256SUMS")
			[ -n "$sum" ] || { echo "${f##*/} is not listed in SHA256SUMS of $repo $tag" >&2; exit 1; }
			[ "$(sha256sum "$f" | cut -d' ' -f1)" = "$sum" ] || { echo "${f##*/}: checksum mismatch" >&2; exit 1; }
		done
		echo "$repo $tag: checksums verified (SHA256SUMS)"
	fi
	echo "$repo $tag -> ${dir#"$OUT"/}:"; ls -l "$dir"
	publish=true
done 3< "$LIST"

echo "publish=$publish"
[ -z "${GITHUB_OUTPUT:-}" ] || echo "publish=$publish" >> "$GITHUB_OUTPUT"
