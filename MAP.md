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

## Pinned tools

- Start: `tools/bin/pinned`, the launcher gates run scanners and linters through.
- Test: `go test ./tools/pinned/...`, against a local release server.

## Nightly

- Start: `.github/workflows/nightly.yml` and the `tools/bin/nightly-*` and `e2e-coverage` it
  runs; `nightly-report` writes the issue. Fuzz targets are `Fuzz*` tests.
- Test: `go test ./tools/bin/nightly-report/`; the rest runs in the nightly.

## Test selection

- Start: `.github/workflows/go-ci.yml`, which runs what `itos-cc tests plan` selects with the
  itos-cc that `.github/go-ci/itos-cc.sha256` names. The smoke set is marked in the code: the line
  `//itoscc:smoke` in a test's doc comment, one test per package; `itos-cc tests smoke check`.
