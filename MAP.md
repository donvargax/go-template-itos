# Map

Where to start in each part of the code. Each entry names the files to read first, the fake
that stands in for its port in tests and the command that tests it. Add an entry when a slice
or domain is added; keep each to a few lines and say where to look, not what the code does.

## Counting

- Start: `internal/engine/counting/domain/count.go`, the domain that counts lines and words, and
  `internal/engine/counting/port/files.go`, the `Files` port it reads through.
- Adapter: `internal/engine/counting/disk/files.go`, the read-only disk implementation of the port.
- Fake: `internal/engine/counting/port/porttest/files.go`, the in-memory `Files` the domain's
  tests use, and `files_contract.go`, `FilesContract`, which the fake's and the disk adapter's tests
  both run.
- Test: `go test ./internal/engine/counting/...`

## Import rules

- Start: `.golangci.yml`, which gives each package a role by its path and refuses any Go code
  under `internal` that has none, and `tools/architecture`, the graph check that resolves the
  owner and layer arrows depguard cannot. The fixtures that prove both are
  `tools/testdata/architecture/cases.json`, a case per arrow.
- Test: `tools/bin/architecture-check`, which inspects the repository and then runs the fixtures.

## Pinned tools

- Start: `tools/bin/pinned`, the launcher every gate runs scanners and linters through; its cache is
  in the git common directory, shared by all worktrees.
- Test: `go test ./tools/pinned/...`, which runs the launcher against a local release server.

## Nightly

- Start: `.github/workflows/nightly.yml`, which calls `go-ci.yml` for each platform, runs
  `tools/bin/nightly-fuzz`, `tools/bin/nightly-properties` and `tools/bin/e2e-coverage`, and ends
  with a call of `go-nightly-red.yml`, the Nightly red issue from the jobs API and the
  `go-test-json-*` artifacts. Fuzz targets are `Fuzz*` tests, as
  `FuzzCount` in `internal/engine/counting/domain`.
- Test: `go tool actionlint`; the scripts and the workflows run only in the
  nightly (`gh workflow run nightly.yml --ref <branch>`).
