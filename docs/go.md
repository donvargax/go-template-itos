# Go design and quality

This guide adds what is specific to Go to `docs/engineering.md`, which it does not repeat.
It describes what this project actually holds and checks. The policy is harvested from
[itos-template](https://github.com/donvargax/itos-template) (its decisions on thin layers
over a domain, unit tests with fakes, rapid properties and the OS as a value), adapted to
this module with its owner's permission (`CONTRIBUTORS.md`).

## Packages

The code follows decision 11 (`docs/decisions/`): a shared domain is an engine, and a command
is a slice that uses engines through their ports and never another slice.

- An engine is `internal/engine/<name>/{domain,port,port/porttest,<adapter>}`.
- A slice is `internal/slices/<cmd>/{command,domain,port,<adapter>}`. This stack has no command
  line, so it has engines only; the command-line feature adds the slices and the UI.

The counting example is one engine, `internal/engine/counting`:

- `domain` owns counting and its result, and reads input only through its port. A function that
  calls the port takes a `context.Context` first (decision 7); pure logic, such as counting
  bytes, takes none.
- `port` declares `Files` and its sealed set of failures, `Missing` and `Unreadable`.
  `Files.Read` takes the context first.
- `port/porttest` holds our in-memory fake of `Files` for the domain's tests and `FilesContract`,
  the one suite the fake and the disk adapter both pass; a new port gets its own.
- `disk` is the adapter. It reads real files and translates OS errors into the port's failures.

The domain is shared, not part of any command, so a second command reuses counting through its
port without reaching into another command's package. A context carries cancellation and
deadlines only, always as the first parameter and never in a struct or as a value.

The rules are taken from itos-container's `.golangci.yml` and its `tools/architecture`, and are
default-deny: Go code under `internal` that no role names is refused.

- `unclassified` refuses a package under `internal` or `pkg` that is not a role below, so a new
  package needs its role before lint accepts it.
- `domain` and `port` import only the standard library packages their exact lists name and the
  engines' packages; `domain-tests` and `port-tests` add the rest of the standard library, and
  the domain's tests rapid.
- `store-ports-io`: a port does no I/O, neither `os`, `net` nor `syscall`. Its tests may read
  fixtures.
- `adapter`: an adapter imports its engine's port and other engines' APIs, no other package of
  ours. Its tests may use `porttest`.
- `porttest`: the fakes import the standard library and engines only.
- `mocks`: no mocking library anywhere. Fakes live in `porttest`.
- `rapid`: the property library only in a domain's own tests.
- forbidigo, taken from itos-template: `runtime.GOOS` is read only where an edge hands the OS in
  as a value, nothing prints with `fmt.Print*`, `print` or `println` outside the writers the UI
  hands down, `os.Exit`, `syscall.Exit` and `log.Fatal*` are for cmd alone, and nothing panics.
  Tests may ask the OS, exit and panic; `tools/` holds programs that print and exit.
- nolintlint: each `//nolint` names its linter and says why, and one that silences nothing is
  reported.

`tools/bin/architecture-check` runs the graph check, which the import prefixes of depguard
cannot express: an engine's domain imports no adapter, an adapter imports no other engine's
adapter, test support is never linked into a binary, only cmd imports a slice from outside the
slices, and a `//nolint` of depguard is refused.

### Adding a package

A package under `internal/engine/<name>/` has the role its folder names, `domain`, `port`,
`port/porttest` or an adapter, and no other folder is accepted until the rules name it. Lint or
the check refusing an import after you add one means the package is in the wrong role; move it,
never loosen a rule.

- A new engine needs no edit to the rules. Its `domain` is measured by `tools/bin/domain-coverage`
  from then on, held to 80%.
- A new adapter is a folder beside `domain` and `port`; it imports its engine's port.
- Then add the cases the rules must accept and refuse to `tools/testdata/architecture/cases.json`:
  `Kind` `lint` names the depguard rules that must refuse an import, `graph` the check's
  violation, and `allow` an arrow both must accept. The check runs the linter mise pins and itself
  over each case in a module of its own, so a rule that stops matching fails there instead of
  passing silently.

Code that differs by OS takes the OS as a value. Logic never branches on `runtime.GOOS`. A
build-tagged file holds only a call that one OS lacks, with no mutation site. The counting
example has no OS-specific logic.

## Tests

The domain's unit tests use the `porttest` fake and assert results and typed failures.
The disk adapter's tests use real temporary files, since translating OS errors is what
the adapter does, and run the port's contract suite on them.

Properties use `pgregory.net/rapid` and live in the domain's tests. The counting property
joins newline-terminated pieces and checks that their counts add. Arbitrary concatenation
can join two words, so it is not promised to be additive. Every run sets
`RAPID_CHECKS=1`: one new random case per property, as fast as an example test, with the
seed printed on failure. The nightly runs them at a thousand checks (below).

A push judges and a nightly explores (decision 15). On a push, Linux runs every test and the
architecture check's fixtures, and macOS and Windows run the tests of `internal`, with each
platform's paths, shell and line endings.

`.github/workflows/nightly.yml` runs once a day and by hand. Nothing waits on it.

- `linux`, `macos` and `windows`: each a call of the shared `go-ci.yml`, which runs every test in
  shards and keeps each job's events for the report; `boundary` runs the architecture check's
  fixtures on the three.
- `explore`, on Linux, every step run whatever an earlier one said: the race detector;
  `tools/bin/nightly-fuzz`, each `Fuzz` target for a minute; `tools/bin/nightly-properties`, the
  packages whose tests import rapid at a thousand checks under a seed drawn and printed;
  `tools/bin/e2e-coverage`, which holds each package outside the domain, the ports and test
  support to 80% of its statements, the domain read from `architecture-check --domains`; and
  `itos-cc mutation run --report-only internal`, the whole tree, which reports survivors and
  uncovered lines for a later review and fails on nothing else.
- `red` calls the shared `go-nightly-red.yml`, which keeps one open issue per branch, "Nightly red
  on <branch>", under the label `nightly-red`: the first red night opens it, each red night after
  comments on it, naming each red job, its failed steps and its failing tests from the
  `go-test-json-*` artifacts (`itos-cc tests report --nightly-red`), and a green night closes it.

A failure the nightly finds is fixed by a regression test, or by committing the fuzz input or the
property's fail file it printed, which every push then replays. `FuzzCount` in the counting
domain is the example target: add one wherever hostile input enters.

GitHub schedules a workflow from the default branch only. A project whose default branch has the
code gets the nightly from its `schedule`.

## The TigerStyle rules in Go

`docs/engineering.md` lists the rules adopted from TigerStyle. No check here enforces them
yet, so a reviewer holds the work to them. Where Go changes a rule, this is its form:

- A bound is a `context` deadline or cancel, a bounded channel, a capped slice or a counted
  `for` loop. A retry takes a count and a delay. A queue is a buffered channel with a size.
  A read from outside uses `io.LimitReader` or an equivalent cap.
- Names are camelCase with the unit or qualifier last: `timeoutSeconds`, `latencyMsMax`,
  `retriesMax`, `sizeBytes`. Use `time.Duration` for a span where a type can carry the unit.
- Options are set at the call site. Build `&http.Client{Timeout: timeoutSeconds * time.Second}`
  and never use `http.DefaultClient`, `http.Get` or a `http.Server` with no timeouts.
- Handle every returned `error`: return it with context, or say why it is dropped. Do not
  assign it to `_`.
- No recursion: walk a tree with an explicit stack and a depth limit.
- Test tables are `[]struct{...}` literals. Only each case's own lines are free of the
  70-line count; the loop, setup and assertions around them count.

## Quality checks

CI's `static` and `test` jobs run these checks in order:

- `gofmt`, `go build`, `go vet`, `go mod verify` against `go.sum`, and `go mod tidy -diff`
  so the module files match the code.
- golangci-lint, built with the anti-slop plugin by `golangci-lint custom` (`.custom-gcl.yml`,
  written by `anti-slop init`): the standard linters plus depguard, forbidigo, nolintlint, gosec
  on non-test code, and revive's file-length limit. The step blocks on those; the rules init
  adds (anti-slop, funlen, usetesting, the `time.Sleep` ban) report on the changed lines only,
  in `mise run lint`.
- `tools/bin/architecture-check`, which inspects the packages against the rules above and runs
  the fixtures that prove the rules refuse what they should.
- `go tool actionlint`, which checks the workflows.
- `mise exec -- govulncheck ./...`, with the toolchain `go.mod` names, covering the dependencies
  in use and the standard library.
- Git's config-based hooks from `.anti-slop/hooks.gitconfig`: `git hook run pre-push` and
  `pre-commit` against a staged file that gofmt would change.
- `mise exec -- gitleaks git --redact`, a credential scan of the commits a push or pull request
  brings.
- The tests with `RAPID_CHECKS=1`.
- `tools/bin/domain-coverage`, which requires each domain package to reach 80% statement
  coverage from its own tests.
- `mise exec -- itos-cc mutation run --report-only --count 10 --since <base> --seed <base>
  --fail-uncovered=lines internal`, run fresh on each push. The base is the pull request's base
  or the push's before; a branch's first push has no base and runs the packages with no
  `--since` and no `--fail-uncovered`, seeded by the head. The run is report-only: a surviving
  mutant or a changed line no test reaches is reported for a later review and fails nothing; a
  baseline, preparation, trial or coverage failure still fails the step. No mutation result is
  committed: `.metrics/` is ignored.

Tools are pinned:

- The Go toolchain is pinned in `go.mod`; actionlint is a `tool` dependency there.
- `mise.toml` and `mise.lock` pin golangci-lint, govulncheck, gitleaks and the rest of what
  `anti-slop init` configures, with a checksum per platform. `mise.project.toml` and
  `mise.project.lock` pin what the project adds (itos-cc); select them with `MISE_ENV=project`.
  `anti-slop init` rewrites `mise.toml` and `mise.lock` and refuses a lock it did not write, so
  the project's pins stay in their own file. After editing `mise.project.toml`, run
  `MISE_ENV=project mise lock`, then restore `mise.lock` from git.
- Workflow actions are pinned by digest.

`docs/upgrading.md` says how to move any of these pins.

## Setup

A new project needs no itos. `itos-template new` prints one setup step, the move of
`LICENSE.project` to `LICENSE`, which gives the project its license. From then on the workflow
runs the Go steps and the Linux, macOS and Windows tests on the project's own `main`.

The project starts with no mutation results and commits none. A branch's first push mutates the
whole packages, judging survivors only, and each later push the functions it changes. Both runs
report survivors and fail on nothing else; the review of them comes later.
