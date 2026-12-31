#!/bin/bash
# The one writer of the gh-pages branch: a signed APT repository.
#
#   publish-pages.sh <artifacts-dir>
#
# <artifacts-dir> holds one directory per build, named <package>__<dist>, with
# the .deb/.dsc/tarballs of that build. They are added to the pool, older
# versions beyond $KEEP per source package and those in .github/ci/withdrawn
# are removed, and the indexes of
# every dist in the pool are rebuilt and signed. Packages not in this run stay
# as they are, so building one package never touches the others.
#
# Layout (site root):
#   dists/<dist>/{InRelease,Release,Release.gpg}
#   dists/<dist>/main/binary-<arch>/Packages(.gz,.xz)   dists/<dist>/main/source/Sources(.gz,.xz)
#   dists/<dist>/debug/binary-<arch>/Packages(...)      (-dbgsym packages only)
#   pool/<dist>/{main,debug}/<prefix>/<source>/...
#   ddimension-archive-keyring.gpg / .asc, index.html
#
# Env: APT_SIGNING_KEY  armored private key without passphrase (required)
#      KEEP             versions kept per source package and dist (default 3)
#      REPUBLISH=true   run without new .debs (to apply .github/ci/withdrawn)
#      GH_TOKEN, GITHUB_REPOSITORY, GITHUB_SHA, GITHUB_RUN_ID
#      PAGES_REMOTE / PAGES_BRANCH  override the target (tests)
#      PAGES_SITE_URL   address shown on the index page
#
# The branch is a single orphan commit (the site is state, not history). Pushes
# are a compare-and-swap (--force-with-lease); a run that loses re-reads the
# branch and applies its change again.
set -euo pipefail
ART=$(realpath -m "$1")
KEEP=${KEEP:-3}
BRANCH=${PAGES_BRANCH:-gh-pages}
REPO=${GITHUB_REPOSITORY:-ddimension/debian_repository}
REMOTE=${PAGES_REMOTE:-https://x-access-token:${GH_TOKEN:-}@github.com/$REPO.git}
SITE_URL=${PAGES_SITE_URL:-https://${REPO%%/*}.github.io/${REPO#*/}}
: "${APT_SIGNING_KEY:?APT_SIGNING_KEY is not set}"
HERE=$(cd "$(dirname "$0")" && pwd)
[ "${REPUBLISH:-}" = true ] || compgen -G "$ART/*__*/*.deb" >/dev/null || { echo "no <package>__<dist>/*.deb in $ART" >&2; ls -laR "$ART" >&2; exit 1; }

export GNUPGHOME; GNUPGHOME=$(mktemp -d)
WORK=$(mktemp -d); trap 'rm -rf "$WORK" "$GNUPGHOME"' EXIT
gpg --batch --quiet --import <<<"$APT_SIGNING_KEY"
KEYID=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr:/{print $10; exit}')

apply() {   # build the new site state in $SITE
	local SITE=$1 d pkg dist f src comp prefix dest
	for d in "$ART"/*__*/; do
		[ -d "$d" ] || continue
		d=${d%/}; pkg=${d##*/}; dist=${pkg##*__}; pkg=${pkg%__*}
		src=$(awk '/^Source:/{print $2; exit}' "$d"/*.dsc 2>/dev/null || echo "$pkg")
		case $src in lib?*) prefix=${src:0:4} ;; *) prefix=${src:0:1} ;; esac
		for f in "$d"/*; do
			case ${f##*/} in
			*-dbgsym_*.deb|*.ddeb) comp=debug ;;
			*.deb|*.dsc|*.tar.*) comp=main ;;
			*) continue ;;
			esac
			dest="$SITE/pool/$dist/$comp/$prefix/$src"
			mkdir -p "$dest"; cp -f "$f" "$dest/"
		done
	done
	python3 "$HERE/apt-retention.py" "$SITE/pool" "$KEEP" "$HERE/withdrawn"
	for dist in "$SITE"/pool/*/; do
		dist=${dist%/}; dist=${dist##*/}
		index_dist "$SITE" "$dist"
	done
	gpg --batch --armor --export "$KEYID" > "$SITE/ddimension-archive-keyring.asc"
	gpg --batch --export "$KEYID" > "$SITE/ddimension-archive-keyring.gpg"
	python3 "$HERE/make-index-html.py" "$SITE" "$SITE_URL" > "$SITE/index.html"
	touch "$SITE/.nojekyll"
}

index_dist() {
	local SITE=$1 dist=$2 comp arch archs out
	(
	cd "$SITE"
	rm -rf "dists/$dist"
	archs=$(find "pool/$dist" -name '*.deb' | sed -n 's/.*_\([a-z0-9]*\)\.deb$/\1/p' | grep -vx all | sort -u | xargs)
	[ -n "$archs" ] || archs=amd64
	for comp in main debug; do
		[ -d "pool/$dist/$comp" ] || mkdir -p "pool/$dist/$comp"
		for arch in $archs; do
			out="dists/$dist/$comp/binary-$arch"; mkdir -p "$out"
			apt-ftparchive --arch "$arch" packages "pool/$dist/$comp" > "$out/Packages"
			gzip -9nk "$out/Packages"; xz -k "$out/Packages"
		done
		out="dists/$dist/$comp/source"; mkdir -p "$out"
		apt-ftparchive sources "pool/$dist/$comp" > "$out/Sources"
		gzip -9nk "$out/Sources"; xz -k "$out/Sources"
	done
	apt-ftparchive \
		-o APT::FTPArchive::Release::Origin=ddimension \
		-o APT::FTPArchive::Release::Label=ddimension \
		-o APT::FTPArchive::Release::Suite="$dist" \
		-o APT::FTPArchive::Release::Codename="$dist" \
		-o APT::FTPArchive::Release::Architectures="$archs" \
		-o APT::FTPArchive::Release::Components="main debug" \
		-o APT::FTPArchive::Release::Description="ddimension packages for Debian $dist" \
		release "dists/$dist" > "$WORK/Release"
	mv "$WORK/Release" "dists/$dist/Release"
	gpg --batch --yes --local-user "$KEYID" --clearsign -o "dists/$dist/InRelease" "dists/$dist/Release"
	gpg --batch --yes --local-user "$KEYID" -abs -o "dists/$dist/Release.gpg" "dists/$dist/Release"
	)
}

for attempt in 1 2 3 4 5; do
	SITE="$WORK/site.$attempt"
	if git clone -q --depth 1 --branch "$BRANCH" "$REMOTE" "$SITE" 2>/dev/null; then
		lease=$(git -C "$SITE" rev-parse HEAD)
	else
		git init -q -b "$BRANCH" "$SITE"; lease=
	fi
	apply "$SITE"
	git -C "$SITE" checkout -q --orphan publish
	git -C "$SITE" add -A
	git -C "$SITE" -c user.name="github-actions[bot]" \
		-c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
		commit -q -m "publish ${GITHUB_SHA:-local} (run ${GITHUB_RUN_ID:-local})"
	if git -C "$SITE" push -q --force-with-lease="refs/heads/$BRANCH:${lease}" \
		"$REMOTE" "publish:refs/heads/$BRANCH"; then
		echo "published to $BRANCH"; exit 0
	fi
	echo "push lost the race (attempt $attempt), retrying" >&2
	sleep $((RANDOM % 20 + 5))
done
echo "giving up" >&2; exit 1
