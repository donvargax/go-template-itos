#!/bin/bash
# The release acceptance cases: version.sh and notes.sh over example repositories, one commit
# range each. The cases are those of the release programs this replaced (their TestBumpOf,
# TestBreakingBeforeOne, TestNotConventional, TestBinaryMoved, TestBreakingRemoval and the notes'
# TestRender and TestMovedNotes), checked against what svu and git-cliff and the glue now give.
# Needs svu, git-cliff, go, jq and git on the PATH (mise exec -- with MISE_ENV=release).
#
#	mise exec -- .github/actions/release-version/test.sh [<path to the project's cliff.toml>]
set -u
here=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
VERSION=$here/version.sh
NOTES=$here/../release-notes/notes.sh
CLIFF=$(realpath "${1:-.github/release/cliff.toml}")
G=$(command -v git)
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@t GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@t
export GITHUB_REPOSITORY=owner/proj
fails=0

mk() { # a repository with one command, its module path $1
	dir=$(mktemp -d); cd "$dir" || exit 2
	$G init -q -b main
	mkdir -p cmd/proj dep1
	printf 'module %s\n\ngo 1.24\n\nrequire example.com/dep v0.0.0\n\nreplace example.com/dep => ./dep1\n' "${1:-example.com/x}" > go.mod
	printf 'module example.com/dep\n\ngo 1.24\n' > dep1/go.mod
	printf 'package dep\n\nfunc F() int { return 1 }\n' > dep1/dep.go
	printf 'package main\n\nimport "example.com/dep"\n\nfunc main() { _ = dep.F() }\n' > cmd/proj/main.go
	$G add -A; $G commit -qm "chore: start"
}
c() { echo "$RANDOM$RANDOM" >> f.txt; $G add -A; $G commit -q -m "$1"; }
field() { sed -n "s/^$1=//p"; }
check() { # name want got
	if [ "$2" = "$3" ]; then printf 'ok   %s\n' "$1"; else printf 'FAIL %s: want %q, got %q\n' "$1" "$2" "$3"; fails=$((fails+1)); fi
}
bump() { # name tag want-next want-bump messages...
	name=$1 tag=$2 want=$3 wb=$4; shift 4
	mk; [ -z "$tag" ] || { $G commit -q --allow-empty -m "feat: base"; $G tag "$tag"; }
	for m in "$@"; do c "$m"; done
	out=$("$VERSION" 2>/dev/null); status=$?
	check "$name next" "$want" "$(printf '%s\n' "$out" | field next)"
	[ -z "$wb" ] || check "$name bump" "$wb" "$(printf '%s\n' "$out" | field bump)"
	[ "$status" = 0 ] || [ -n "$want" ] || return 0
}

bump "first feat" "" 0.1.0 minor "feat: a"
bump "no release yet, only a fix" "" 0.0.1 patch "fix: a"
bump "feat after v0.1.0" v0.1.0 0.2.0 minor "feat: a"
bump "fix after v0.1.0" v0.1.0 0.1.1 patch "fix: a"
bump "breaking header before 1.0" v0.1.0 0.2.0 major "feat!: a key goes"
bump "breaking footer before 1.0" v0.1.0 0.2.0 major $'fix: a bug\n\nBREAKING-CHANGE: a key goes'
bump "breaking removal after 1.0" v1.0.0 "" "" "refactor!: a key goes"   # the path says v1: refused
bump "feat after v1.0.0" v1.0.0 1.1.0 minor "feat: a"
bump "fix and feat" v0.1.0 0.2.0 minor "fix: a" "feat: b"
bump "scoped feat" v0.1.0 0.2.0 minor "feat(x): a"
bump "docs, ci and test only" v0.1.0 "" none "docs: a" "ci: b" "test: c"
bump "dependency bump only" v0.1.0 "" none "build(deps): bump x"
bump "perf and revert only" v0.1.0 "" none "perf: faster" "revert: x"
bump "a free-form header" v0.1.0 0.1.1 patch "Update the readme"
bump "a default merge header" v0.1.0 "" none "Merge pull request #7 from owner/topic"

# A major the module path does not carry is refused, exit 1, nothing printed (a v2 tag needs /v2).
mk example.com/x; $G commit -q --allow-empty -m "feat: base"; $G tag v1.0.0; c "feat!: a key goes"
printf 'module example.com/x\n' > /dev/null
out=$("$VERSION" 2>/dev/null); st=$?
# svu --v0 caps only a v0: after 1.0 the breaking change is a v2.0.0 the path must carry.
check "a v2 the path lacks is refused" "1" "$st"
check "refused prints no version" "" "$(printf '%s\n' "$out" | field next)"
mk example.com/x/v2; $G commit -q --allow-empty -m "feat: base"; $G tag v1.0.0; c "feat!: a key goes"
check "a v2 the path carries" "2.0.0" "$("$VERSION" 2>/dev/null | field next)"

# What the binary is built from, over a last release at v0.1.0 (itos-template's decision 23).
moved() { # name want-bump  setup-command...
	name=$1 want=$2; shift 2
	mk; $G commit -q --allow-empty -m "feat: base"; $G tag v0.1.0
	"$@"; $G add -A; $G commit -q -m "build(deps): a bump"
	out=$("$VERSION" 2>/dev/null)
	check "$name" "$want" "$(printf '%s\n' "$out" | field bump)"
}
case_dep_moved() { printf 'package dep\n\nfunc F() int { return 2 }\n' > dep1/dep.go; mkdir dep2; printf 'module example.com/dep\n\ngo 1.24\n' > dep2/go.mod; printf 'package dep\n\nfunc F() int { return 2 }\n' > dep2/dep.go; sed -i 's|=> ./dep1|=> ./dep2|' go.mod; }
case_toolchain() { printf 'toolchain go1.24.1\n' >> go.mod; }
case_gosum() { echo "example.com/other v1.0.0 h1:abc=" >> go.sum; }
case_tool_dep() { printf 'tool example.com/dep\n' >> go.mod; }
case_workflow() { mkdir -p .github/workflows; echo "name: x" > .github/workflows/x.yml; }
moved "a module the binary links moved" patch case_dep_moved
moved "the toolchain line moved" patch case_toolchain
moved "go.sum alone moved" none case_gosum
moved "a workflow's action moved" none case_workflow
mk; $G commit -q --allow-empty -m "feat: base"; $G tag v0.1.0; case_dep_moved; $G add -A; $G commit -q -m "feat: a thing"
check "a feat beside a moved module" "minor" "$("$VERSION" 2>/dev/null | field bump)"

# A shallow clone stops the version with exit 2, never a guess.
mk; $G commit -q --allow-empty -m "feat: base"; $G tag v0.1.0; c "feat: a"
sh=$(mktemp -d); $G clone -q --depth 1 "file://$PWD" "$sh/clone"; (cd "$sh/clone" && "$VERSION" >/dev/null 2>&1); check "a shallow clone is refused" 2 $?

# The notes: the range's commits, why the version is what it is, every breaking change and
# Upgrading footer, then how to check the binary.
mk; $G commit -q --allow-empty -m "feat: base"; $G tag v0.1.0
c $'feat!: drop a flag\n\nBREAKING-CHANGE: use --x'
c $'fix: a bug\n\nUpgrading: none'
c "docs: say so"
notes=$(CLIFF_CONFIG=$CLIFF "$NOTES" 1.0.0 v0.1.0)
for want in \
	"# proj 1.0.0" \
	"Cut by CI from the 3 commits since v0.1.0: 1 feat, 1 fix and 1 breaking change," \
	"https://github.com/owner/proj/compare/v0.1.0...v1.0.0" \
	"### Features" "Drop a flag" \
	"Breaking," "> use --x" \
	"\`proj --version\` prints \`proj 1.0.0\`" \
	"gh attestation verify <archive> -R owner/proj"; do
	case "$notes" in *"$want"*) printf 'ok   notes hold %s\n' "$want" ;; *) printf 'FAIL notes lack %q:\n%s\n' "$want" "$notes"; fails=$((fails+1)) ;; esac
done
upg=${notes#*## Upgrading}; wh=${notes%%## Upgrading*}
case "$wh" in *"## What changed"*) check "Upgrading follows What changed" yes yes ;; *) check "Upgrading follows What changed" yes no ;; esac
[ "${#upg}" -lt "${#notes}" ] || check "notes have an Upgrading section" yes no

mk; c $'fix: a bug\n\nUpgrading: run the migration\n  then restart'
first=$(CLIFF_CONFIG=$CLIFF "$NOTES" 0.1.0 "")
case "$first" in *"since the first commit"*) check "a first release names the first commit" yes yes ;; *) check "a first release names the first commit" yes no ;; esac
case "$first" in *"compare/"*) check "a first release links no comparison" no yes ;; *) check "a first release links no comparison" no no ;; esac
case "$first" in *"> run the migration"*"> then restart"*) check "an Upgrading footer is quoted whole" yes yes ;; *) check "an Upgrading footer is quoted whole" yes no ;; esac

moved_notes=$(mk; $G commit -q --allow-empty -m "feat: base"; $G tag v0.1.0; c "build(deps): bump"; CLIFF_CONFIG=$CLIFF "$NOTES" 0.1.1 v0.1.0 "dep moved")
case "$moved_notes" in *"no feat, no fix and no breaking change, but the binary is built from what moved beneath it"*"Nothing to change"*) check "a moved binary's notes say nothing is to change" yes yes ;; *) check "a moved binary's notes say nothing is to change" yes no ;; esac

[ "$fails" = 0 ] || { echo "$fails failed" >&2; exit 1; }
echo "release acceptance: all passed"
