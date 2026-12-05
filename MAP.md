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

- Start: `.golangci.yml`, each package's role by its path; `go-architecture.yml`, the graph
  check for arrows depguard cannot hold.
- Test: `mise run lint`

## Count slice

- Start: `internal/slices/count/command/count.go`, the `Query` and handler, with `classify.go`
  and `input.go`; `.../count/stdin`, the adapter for `-`.
- UI: `internal/cli/cli.go`; `cmd/go-template-itos/main.go` assembles.
- Scenarios: `features/*.feature`, steps in `features/steps.go`, run by `cmd`'s
  `scenarios_test.go` and `features/features_test.go`.
- Test: `go test ./cmd/... ./internal/... ./features -count=1`
- Removing the sample: `docs/count-sample.md`, applying `tools/count-sample.patch`;
  Template check runs those steps on a render.

## Release

- Start: `.github/workflows/go-release.yml`, the shared release `ci.yml` calls; `.goreleaser.yaml`;
  `.github/release/cliff.toml`, the notes' sections; `mise.release.toml`, the pins; the glue in
  `.github/actions/release-version` and `release-notes`.
- Test: `MISE_ENV=release mise exec -- .github/actions/release-version/test.sh`

## Tools and nightly

- Start: `mise.toml` and `mise.project.toml`, the scanner pins; `nightly.yml`, calling
  `go-nightly-explore.yml`, and `go-nightly-red.yml`, the issue. Fuzz targets: `Fuzz*` tests.
- Test: `mise install --locked`, then `MISE_ENV=project,release mise install --locked`

## Test selection

- Start: `.github/workflows/go-ci.yml`, which runs what `itos-cc tests plan` selects; flags in
  `features/select.go`. Smoke marks: `@smoke` on a scenario, `//itoscc:smoke` in a doc comment.
