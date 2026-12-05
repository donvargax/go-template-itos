# Upgrading

Read the current branch's configuration and tool comments before moving a pin. Preserve verified
checksums when upgrading the tools mise installs; never update only a version beside a stale
lock. `mise.toml` and `mise.lock` belong to `anti-slop init`; move those pins by upgrading
anti-slop and running init again. The project's own pins are in `mise.project.toml`: edit a
version, run `MISE_ENV=project mise lock`, restore `mise.lock` from git, and commit
`mise.project.lock`.

Go dependencies are locked in go.mod/go.sum. Use the project's gates to check module
verification and tidy-diff, and review code and vulnerability results before an update lands.
The Go toolchain is pinned too: its standard library is part of the resulting code, so security
patches matter even when module versions stay unchanged.

Tools by itos's owner can be pinned on release. Other updates normally wait seven days, with
security fixes following the existing security-update policy. A Go release moves go.mod's
toolchain line as soon as CI passes on its pull request, since its standard library carries
security patches. Renovate reads `.github/renovate.json5` from `main`, so its requests follow
that file's managers, land through rebased pull requests and are judged by the project's own CI.

Renovate reads the mise files too. It cannot refresh a lock, so a bumped version beside the old
lock fails the pull request's CI and never lands. To land it, check out the pull request's
branch, run `MISE_ENV=project mise lock`, restore `mise.lock` from git, commit and push. CI then
runs again on the same pull request.

The committed file alone does not make Renovate run: install the Renovate App on the repository
and see a pull request open before counting on it. The file cannot prove the App is installed.

Mutation runs fresh in CI on each push, so a move of itos-cc needs no records renewed.

git-cliff publishes a `.sha512` file per archive rather than a checksums file: move its pin by
checking each archive against that file first, then pinning the archive's SHA-256.

The release job in `ci.yml` runs only on a push to `main`, after the ci and platform jobs pass,
and cuts a release when the commits since the last tag call for one: GoReleaser's five archives
and `checksums.txt`, the archives attested, published with the notes git-cliff
writes from `.github/release/cliff.toml`.
