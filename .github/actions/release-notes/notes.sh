#!/bin/sh
# The release notes, on stdout: git-cliff (pinned in mise.release.toml) over the range, with
# the project's .github/release/cliff.toml (CLIFF_CONFIG). The notes are generated, never committed, and published as the
# release's description once the archives are attested.
#
#	mise exec -- notes.sh <version> [<last tag>] [<why the binary moved>]
#
# GITHUB_REPOSITORY names the repository the links and the attestation check point to.
set -eu
version=${1:?usage: notes <version> [<last tag>] [<why>]}
from=${2:-}
why=${3:-}
config=${CLIFF_CONFIG:-.github/release/cliff.toml}
cmd=$(find cmd -mindepth 1 -maxdepth 1 -type d | sort | head -1)
RELEASE_NAME=$(basename "$cmd")
RELEASE_REPOSITORY=${GITHUB_REPOSITORY:?GITHUB_REPOSITORY names the repository}
RELEASE_FROM=$from
RELEASE_WHY=$why
export RELEASE_NAME RELEASE_REPOSITORY RELEASE_FROM RELEASE_WHY
range=
[ -z "$from" ] || range="$from..HEAD"
# shellcheck disable=SC2086 # the range is one word or none
exec git-cliff --config "$config" --tag "v$version" --strip all $range
