#!/bin/bash
# Which packages a run builds, as a JSON matrix for GitHub Actions.
#
#   plan.sh all                 every package in .github/ci/packages
#   plan.sh list "a b"          the named ones
#   plan.sh changed <base-sha>  those whose directory changed since <base-sha>;
#                               a change under .github/ builds all of them
#   plan.sh watch               every package that has a debian/watch
# Prints {"include":[{"package":"asterisk","dist":"trixie"},...]}
set -euo pipefail
cd "$(dirname "$0")/../.."
mapfile -t all < <(grep -vE '^\s*(#|$)' .github/ci/packages | awk '{print $1" "$2}')

want() { local p=$1; shift; local w; for w in "$@"; do [ "$w" = "$p" ] && return 0; done; return 1; }

sel=()
case ${1:-all} in
all)   sel=("${all[@]}") ;;
list)  read -ra names <<<"${2:-}"
       for e in "${all[@]}"; do want "${e%% *}" "${names[@]}" && sel+=("$e"); done ;;
watch) for e in "${all[@]}"; do [ -f "${e%% *}/debian/watch" ] && sel+=("$e"); done ;;
changed)
	base=${2:-}
	if [ -z "$base" ] || [ "$base" = 0000000000000000000000000000000000000000 ] \
		|| ! git cat-file -e "$base^{commit}" 2>/dev/null; then
		sel=("${all[@]}")
	else
		mapfile -t files < <(git diff --name-only "$base" HEAD)
		if printf '%s\n' "${files[@]}" | grep -q '^\.github/'; then
			sel=("${all[@]}")
		else
			for e in "${all[@]}"; do
				printf '%s\n' "${files[@]}" | grep -q "^${e%% *}/" && sel+=("$e")
			done
		fi
	fi ;;
*) echo "usage: $0 all|list \"pkgs\"|changed <sha>|watch" >&2; exit 2 ;;
esac

printf '%s\n' "${sel[@]}" | awk 'NF{printf "%s{\"package\":\"%s\",\"dist\":\"%s\"}", (n++?",":""), $1, $2}
	BEGIN{printf "{\"include\":["} END{print "]}"}'
