# go-template-itos

go-template-itos is a command line, built from the Go module
`github.com/itos-corp/go-template-itos` and maintained by itos-corp.
`go-template-itos count <file>` counts a file's lines and words, `-` for standard input, and
prints the counts for a person or one JSON object with `--json`.
To remove this sample before your first command, follow [docs/count-sample.md](docs/count-sample.md).

## What it does

`internal/engine/counting` is the private counting engine beneath the command, with a domain, a
Files port, a disk adapter and an in-memory fake; `internal/slices/count` is the `count`
command's slice, and
`internal/cli` is the UI that turns a typed failure into an exit code and stops a command on
Ctrl-C, exit 130. Lines are logical text lines separated by LF; CRLF is one separator, and a
nonempty final line without a newline counts. Empty input has zero lines. Words are runs
separated by Unicode whitespace, using Go's standard library; punctuation does not split a word.
Thus `hello-world` is one word. The domain has no JSON, flags or exit codes, and file access is
read-only through its port. Its additive property uses newline-terminated pieces to preserve
word boundaries.

The public behaviour lives in [features/](features/README.md) as scenarios, which godog runs
in process against the ports' fakes, and against the binary the harness builds for the platform
it is on where `GO_TEMPLATE_ITOS_FEATURES_BINARY_DRIVER=1` is set. The release machinery a
command line needs, its workflow and its version and notes tools, is here as well.

## Install

```sh
go install github.com/itos-corp/go-template-itos/cmd/go-template-itos@v<version>
```

`@latest` can lag the newest release for a while, since the Go module proxy refreshes its list
of versions on its own schedule; `@v<version>` never does, and the release asks the proxy for
each new version when it publishes. Each release's archives are attested, and
`gh attestation verify <archive> -R itos-corp/go-template-itos` checks one. Every archive holds
`LICENSE`, `README.md` and `THIRD_PARTY_NOTICES.md`, the notices of the modules the binary links
and of Go.

A release can also publish a container image, built by GoReleaser's `kos` section with no
Dockerfile, on a distroless base pinned by digest, for linux/amd64 and linux/arm64, tagged with the
version alone. It is off. To turn it on, set `disable: false` in `.goreleaser.yaml`'s `kos` section
and push that one commit; the release then pushes `ghcr.io/itos-corp/go-template-itos:<version>`,
attests its digest and verifies the attestation before it publishes. Pull it by digest and verify
it:

```sh
docker pull ghcr.io/itos-corp/go-template-itos@sha256:<digest>
gh attestation verify oci://ghcr.io/itos-corp/go-template-itos@sha256:<digest> -R itos-corp/go-template-itos
```

The release's run prints the digest, and the image's page on GitHub lists it.

## Check it

```sh
go build ./...
go test ./...
GO_TEMPLATE_ITOS_FEATURES_BINARY_DRIVER=1 go test ./features -count=1
```

Its other gates are formatting, vet, golangci-lint, the architecture check,
govulncheck, domain coverage of at least 80 percent and a fresh, report-only mutation run over the pushed
commits (survivors are reported, never fail the push); [docs/go.md](docs/go.md) describes each. `.github/workflows/ci.yml` runs them.

## Calling the shared CI

The `test` job in `.github/workflows/ci.yml` is one call to a reusable workflow, `go-ci.yml`, that
the template keeps. It builds, vets and checks gofmt, then runs the tests `itos-cc tests plan`
selects and reports each job through `itos-cc tests report`: the log, the skipped tests with their
reasons, the failures and the slowest tests in the run's summary. Any repository calls it from its
own `ci.yml`, pinned to a commit SHA so that a newer version reaches it only when its own commit
moves it. itos-container is the next to call it.

What runs is the project's smoke set plus what a change names. A push or pull request runs the
smoke set and the scenarios and tests named by a trailer of its commits (`Scenarios: ID-CART-01`,
or `Test:` with a package and a test name). The plan reads only git: the range's commits, the
`@smoke` marks and the diff. A schedule, a manual run, a branch's first push and a range git cannot read run
the full suite, in `full_shards` jobs balanced by the timings the last run kept in the cache. The
plan and why it is what it is are in the run's summary. A job's go test events (or its Cucumber
report) stay as the artifact `go-test-json-<runner>-<job name>`.

```yaml
on:
  pull_request:
  push:
    branches: [main]
permissions:
  contents: read
  actions: read
concurrency:
  group: ci-${{ github.ref }}
  cancel-in-progress: ${{ github.event_name == 'pull_request' }}
jobs:
  test:
    uses: donvargax/go-template-@itos@/.github/workflows/go-ci.yml@adf42b1b3848a048d9c2d5f33d171ae9f6102df0
    with:
      go_test_env: RAPID_CHECKS=1
```

The caller keeps concurrency and grants `contents` and `actions` read, `actions` for the step
durations. A called workflow cannot hold more than its caller grants.

The caller marks its smoke set where each test lives; there is no list to keep. One live scenario of
each feature file carries the tag `@smoke` (or the tag in `smoke_tag`), with a comment above its tags
saying why. A project with no feature file marks one test of each package with unit tests by the line
`//itoscc:smoke` in its doc comment. `itos-cc tests smoke check` holds that complete: the run stops
when a feature file has no live `@smoke` scenario, when a package has no marked test, or when
`@smoke` sits on a `@wip` scenario.

Its inputs are `runner` (default `ubuntu-latest`), `node_cache_path`, `smoke_tag`, `go_test_env`
and `full_shards` (default 4). `go_test_env` is one `KEY=VALUE` to a line for the test step. The
itos-cc release the workflow installs is not an input: `.github/go-ci/itos-cc.sha256` in the
template names it, with the sha256 of its archives, and each job reads that file at the commit the
call is pinned to. The archive goes into the runner's temp directory and runs only when it matches.
When a self-hosted runner's `GOMODCACHE` lies under `node_cache_path`,
setup-go's own cache is off, because its restore fails over a persistent volume and its post step
spends minutes saving.

This project's own call also sets `GO_TEMPLATE_ITOS_FEATURES_BINARY_DRIVER=1` in `go_test_env`, so
the scenarios run against the built binary as well as in process.

## Calling the shared nightly

The nightly is two more calls. Each platform's tests are a call of `go-ci.yml`, which on a
schedule or by hand runs the whole suite in shards, and the nightly ends with one job calling
`go-nightly-red.yml`, which keeps the issue "Nightly red on <branch>" under the label
`nightly-red`: a red night opens it or comments on it, naming each red job, the steps that failed
and the failing tests, and a green night closes it. Both are pinned to a commit SHA.

```yaml
on:
  schedule:
    - cron: "44 11 * * *"
  workflow_dispatch:
permissions:
  contents: read
  actions: read
jobs:
  linux:
    uses: donvargax/go-template-@itos@/.github/workflows/go-ci.yml@adf42b1b3848a048d9c2d5f33d171ae9f6102df0
    with:
      runner: ubuntu-latest
  red:
    needs: [linux]
    if: ${{ !cancelled() }}
    permissions:
      contents: read
      actions: read
      issues: write
    uses: donvargax/go-template-@itos@/.github/workflows/go-nightly-red.yml@adf42b1b3848a048d9c2d5f33d171ae9f6102df0
```

The last job needs every other job, so it runs once they are all done, and grants `contents: read`,
`actions: read` and `issues: write`. It checks the repository out, since `itos-cc tests report`
names packages by `go.mod`'s module, reads the run's jobs from the API, and reads the
`go-test-json-*` artifacts for the tests: `go-ci.yml` keeps one for each test job, and a job of
the caller's own that keeps its `go test -json` or Cucumber report under that name is read too.
It installs the itos-cc release that `.github/go-ci/itos-cc.sha256` names, as `go-ci.yml` does.
Its one input is `runner` (default `ubuntu-latest`, and it needs `bash`, `curl`, `jq` and the
GitHub CLI).

## Hooks

A clone runs the hooks it declares in its own `.git/config`, so a fresh clone has none until it
declares them, and every worktree of the clone runs what the clone declares. Git 2.54 or later
runs hooks declared in config. The project has two, each a few lines of `sh`:

- [`tools/hooks/pre-commit`](tools/hooks/pre-commit) runs gofmt over the staged version of each
  Go file a commit adds, copies, modifies or renames, and names each one gofmt would change. It
  reads the index, not the working tree, so it refuses an unformatted staged file whose working
  copy was fixed later and accepts a formatted one with unstaged edits beside it. It formats
  nothing, stages nothing and skips deleted files; a commit with no staged Go file runs no gofmt.
- [`tools/hooks/pre-push`](tools/hooks/pre-push) refuses a push, with vet's output, when
  `go vet ./...` fails: vet compiles every package and its tests. A plain `git push` pushes
  HEAD, and the hook vets the checked-out tree, which is HEAD's only when the tree is clean; when
  it is not, the hook says so.

Declare both once in each clone, from the top of the working tree:

```sh
git config hook.go-template-itos-pre-commit.event pre-commit
git config hook.go-template-itos-pre-commit.command tools/hooks/pre-commit
git config hook.go-template-itos-pre-push.event pre-push
git config hook.go-template-itos-pre-push.command tools/hooks/pre-push
```

`git hook list pre-commit` and `git hook list pre-push` name what a clone runs.
`tools/bin/pre-commit-check` and `go run ./tools/bin/pre-push-check` prove the hooks: each builds
a scratch repository (the second with a local bare remote), declares the hook as above and makes
real commits or pushes, accepted and refused. CI runs both. Neither proves another clone has
declared the hooks; that clone's `git config` does. golangci-lint, govulncheck and the tests
stay in CI only.

## Working here

Read [AGENTS.md](AGENTS.md) for the project's rules. [docs/CLI.md](docs/CLI.md) holds the
command line's contract and rules, [docs/engineering.md](docs/engineering.md) the shared
engineering rules, [docs/go.md](docs/go.md) Go's, [docs/architecture/05-building-block-view.md](docs/architecture/05-building-block-view.md)
the layer boundaries, [docs/security.md](docs/security.md) the trust boundaries,
[docs/upgrading.md](docs/upgrading.md) how to move dependency pins,
[docs/CONFIG.md](docs/CONFIG.md) the rules for a configuration file the project owns, and
[docs/decisions/](docs/decisions/) its decision records.

## License and provenance

The project is MIT licensed; see [LICENSE](LICENSE). Its infrastructure comes from
donvargax's [itos](https://github.com/donvargax/itos) and
[itos-template](https://github.com/donvargax/itos-template), both AGPL, and reaches it under the
template's permission letting a project made from it choose its terms. The original projects and
third-party dependencies retain their own licenses and notices; [CONTRIBUTORS.md](CONTRIBUTORS.md) records the provenance.
