#!/bin/sh
# The version the next release carries, from the commits since the last one: the tag is the
# version and nothing in the tree holds one. svu (pinned in mise.release.toml) reads the commits;
# the rules it has no flag for are the steps below it, written here because no maintained tool
# holds them (the release workflow's decision 16 and the template's decision 23).
#
# The last release is the newest vX.Y.Z tag reachable from HEAD. Of the commits since it:
#   - a breaking change makes a major, or a minor before 1.0; else a feat makes a minor; else a
#     fix makes a patch (svu next --v0);
#   - else a commit whose header is not a Conventional Commit makes a patch, and stderr names each
#     by short hash and header; a merge is skipped, its parents being read;
#   - else a patch when the binary is built from something else than the last release was: the
#     modules ./cmd/* links on each platform .goreleaser.yaml builds, or go.mod's toolchain;
#   - else nothing is released.
# A version whose major go.mod's module path does not carry (/vN from v2, nothing below) is refused:
# Go's module proxy would refuse that tag.
#
# Prints key=value lines for $GITHUB_OUTPUT: last, next, bump (major, minor, patch or none), range
# and why (what moved beneath the binary, when that made the patch). Exit 0 computed (next may be
# empty), 1 the version is refused, 2 the history or go.mod could not be read.
#
#	mise exec -- version.sh
set -eu

die() { echo "release version: $*" >&2; exit "${2:-2}"; }

[ "$(git rev-parse --is-shallow-repository)" = false ] || die "a shallow clone may hide the last tag or the commits: fetch the whole history"

last=$(git tag --merged HEAD --list 'v[0-9]*.[0-9]*.[0-9]*' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -1 || true)
base=${last:-v0.0.0}
range=HEAD
[ -z "$last" ] || range="$last..HEAD"

# svu reads the tag it is told to start from, whatever is reachable: --tag.mode current.
next=$(svu next --v0 --tag.mode current) || die "svu failed"
bump=none
if [ "$next" != "$base" ]; then
	bump=patch
	nm=${next#v}; bm=${base#v}
	[ "${nm%%.*}" = "${bm%%.*}" ] || bump=major
	if [ "$bump" = patch ]; then
		rest_n=${nm#*.}; rest_b=${bm#*.}
		[ "${rest_n%%.*}" = "${rest_b%%.*}" ] || bump=minor
	fi
	# Before 1.0 a breaking change moves the minor: report it as the major it is.
	if [ "$bump" = minor ] && [ "${bm%%.*}" = 0 ] && git log --format=%B "$range" | grep -Eq '^BREAKING[ -]CHANGE: ' ; then bump=major; fi
	if [ "$bump" = minor ] && [ "${bm%%.*}" = 0 ] && git log --no-merges --format=%s "$range" | grep -Eq '^[a-zA-Z]+(\([^)]*\))?!: '; then bump=major; fi
fi
why=

if [ "$bump" = none ]; then
	# Not a Conventional Commit: a patch, named; a default merge header is skipped.
	bad=$(git log --no-merges --format='%h %s' "$range" | grep -Ev '^[0-9a-f]+ ([a-zA-Z]+(\([^)]*\))?!?: |Merge )' || true)
	if [ -n "$bad" ]; then
		printf '%s\n' "$bad" | sed 's/^/release version: read as a patch, not a Conventional Commit: /' >&2
		bump=patch
		next=$(svu patch --tag.mode current)
	elif [ -n "$last" ]; then
		cmd=$(find cmd -mindepth 1 -maxdepth 1 -type d 2>/dev/null | sort | head -1 || true)
		if [ -n "$cmd" ]; then
			tmp=$(mktemp -d)
			trap 'rm -rf "$tmp"' EXIT
			built() { # the modules and toolchain a commit's binary is built from
				dir=$tmp/$1; mkdir -p "$dir"
				git archive "$2" | tar -x -C "$dir"
				(
					cd "$dir"
					echo "toolchain $(go mod edit -json | jq -r '.Toolchain // .Go')"
					for target in linux/amd64 linux/arm64 darwin/amd64 darwin/arm64 windows/amd64; do
						GOOS=${target%/*} GOARCH=${target#*/} CGO_ENABLED=0 go list -deps \
							-f '{{with .Module}}{{if not .Main}}module {{.Path}} {{if .Replace}}{{.Replace.Path}} {{.Replace.Version}}{{else}}{{.Version}}{{end}}{{end}}{{end}}' "./$cmd"
					done
				) | sort -u > "$tmp/$1.txt"
			}
			built before "$last" || die "cannot read what $last was built from"
			built after HEAD || die "cannot read what HEAD is built from"
			if ! cmp -s "$tmp/before.txt" "$tmp/after.txt"; then
				bump=patch
				next=$(svu patch --tag.mode current)
				why=$(diff "$tmp/before.txt" "$tmp/after.txt" | sed -n 's/^[<>] //p' | tr '\n' ';')
				echo "release version: the binary is built from what moved: $why" >&2
			fi
		fi
	fi
fi

if [ "$bump" = none ]; then
	printf 'last=%s\nnext=\nbump=none\nrange=%s\nwhy=\n' "$last" "$range"
	echo "release version: nothing a user can feel changed since ${last:-the first commit}" >&2
	exit 0
fi
version=${next#v}

# The module path must carry the major, as Go's proxy reads tags.
path=$(go list -m 2>/dev/null || true)
if [ -n "$path" ]; then
	major=${version%%.*}
	suffix=$(printf '%s' "$path" | sed -nE 's|.*/v([0-9]+)$|\1|p')
	if [ "$major" -ge 2 ]; then
		[ "$suffix" = "$major" ] || die "$version needs a module path ending in /v$major, and go.mod's is $path: move the path first, in its own commits" 1
	elif [ -n "$suffix" ]; then
		die "$version needs a module path with no /v$suffix suffix, and go.mod's is $path" 1
	fi
fi

printf 'last=%s\nnext=%s\nbump=%s\nrange=%s\nwhy=%s\n' "$last" "$version" "$bump" "$range" "$why"
echo "release version: $bump release $version since ${last:-the first commit}" >&2
