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

- Start: `.golangci.yml`, each package's role by its path, and `.github/workflows/go-architecture.yml`,
  the graph check for arrows depguard cannot hold.
- Test: `GOWORK=off mise exec -- golangci-lint custom && mise exec -- .anti-slop/custom-gcl run ./...`

## Pinned tools

- Start: `mise.toml` and `mise.lock` (`anti-slop init` writes them) and `mise.project.toml`,
  the pins gates run scanners and linters through.
- Test: `mise install --locked` and `MISE_ENV=project mise install --locked`.

## Nightly

- Start: `.github/workflows/nightly.yml`, which calls `go-ci.yml` for each platform, runs
  `go-nightly-explore.yml` for the fuzz targets, the properties and the mutation run, and ends
  with a call of `go-nightly-red.yml`, the Nightly red issue from the jobs API and the
  `go-test-json-*` artifacts. Fuzz targets are `Fuzz*` tests.
- Test: `go tool actionlint`; the rest runs in the nightly.

## Test selection

- Start: `.github/workflows/go-ci.yml`, which runs what `itos-cc tests plan` selects with the
  itos-cc that `.github/go-ci/itos-cc.sha256` names. The smoke set is marked in the code: the line
  `//itoscc:smoke` in a test's doc comment, one test per package; `itos-cc tests smoke check`.
