# Map

Where to start in each part of the code: the files to read first, the fake for its port and the
test command. Add an entry for each slice or domain; say where to look, not what the code does.

## Counting

- Start: `internal/engine/counting/domain/count.go`, the domain, and `port/files.go`, the `Files`
  port it reads through.
- Adapter: `disk/files.go`, the read-only disk implementation.
- Fake: `port/porttest/files.go`, the in-memory `Files`; `files_contract.go`, the contract the
  fake and the disk adapter both pass.
- Test: `go test ./internal/engine/counting/...`

## Import rules

- Start: `.golangci.yml`, each package's role by its path, and `tools/architecture`, the graph
  check for arrows depguard cannot hold; fixtures: `tools/testdata/architecture/cases.json`.
- Test: `tools/bin/architecture-check`.

## Count slice

- Start: `internal/slices/count/command/count.go`, the `Query` and handler, with `classify.go`
  and `input.go`; `.../count/stdin`, the adapter for `-`.
- UI: `internal/cli/cli.go`; `cmd/go-template-itos/main.go` assembles.
- Scenarios: `features/*.feature`, steps in `features/steps.go`, run by `cmd`'s
  `scenarios_test.go` and `features/features_test.go`.
- Test: `go test ./cmd/... ./internal/... ./features -count=1`

## Release

- Start: `release.yml`, `.goreleaser.yaml`; `tools/bin/` `release-version`, `release-notes`,
  `notices`; library: `internal/release`.
- Test: `go test ./tools/bin/release-version/`, likewise `release-notes`, `notices`

## Tools and nightly

- Start: `tools/bin/pinned`, the launcher gates run scanners through; `.github/workflows/nightly.yml`,
  which calls `go-ci.yml` for each platform, runs the `tools/bin/nightly-*` scripts and ends with a
  call of `go-nightly-red.yml`, the Nightly red issue from the jobs API and the `go-test-json-*`
  artifacts. Fuzz targets are `Fuzz*` tests.
- Test: `go test ./tools/pinned/...`, and `go tool actionlint` for the workflows

## Test selection

- Start: `.github/workflows/go-ci.yml`, which runs what `itos-cc tests plan` selects, with the
  itos-cc `.github/go-ci/itos-cc.sha256` names; flags in `features/select.go`. Smoke marks:
  `@smoke` on a scenario, `//itoscc:smoke` in a test's doc comment.
