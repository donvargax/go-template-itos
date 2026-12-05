# Removing the count sample

The project starts with one example command, `count`, so the layout has something to follow:
the slice `internal/slices/count`, its engine `internal/engine/counting`, the scenarios in
`features/count.feature` and the notes that describe them. Keep it while you learn the layout,
and remove it before your first command so no one maintains a sample.

## Steps

From a clean checkout, run

```sh
tools/bin/remove-count
```

and read `git status` and `git diff`. It does these things, in this order:

1. Applies `tools/count-sample.patch`, which edits the files that name the sample: `cmd` (the
   command and its adapters), its tests, `features/steps.go`, `features/cli.feature`,
   `features/completion.feature`, `features/README.md`, `.golangci.yml` and `itos-cc.yaml`,
   and the `README.md`, `AGENTS.md`, `MAP.md` and `docs` text about it.
2. Deletes `internal/slices/count`, `internal/engine/counting` and `features/count.feature`.
3. Runs `go mod tidy`, which drops `pgregory.net/rapid` while nothing imports it.
4. Deletes the patch, this guide and the script.

The patch applies to the project as it was made. If you changed one of those files, it is
refused before anything is touched and these steps are what to do by hand.

## What is left

`version`, `completion` and the hidden `__complete` command, with every scenario of
`features/cli.feature` and `features/completion.feature` that is not about `count`: the
interrupt scenarios `ID-CLI-14` and `ID-CLI-15` and `ID-COMPL-03` ask for `count` by name, so
they go with it. The domain and slice rules in `.golangci.yml` and `tools/bin/architecture-check`
stay: the first engine or slice you add is held by them, and with no domain package
`tools/bin/domain-coverage` and `tools/bin/e2e-coverage` have nothing to measure and succeed.

## Check it

```sh
go build ./... && go vet ./... && go mod tidy -diff
go test -mod=readonly -count=1 ./cmd/... ./internal/... ./features
tools/bin/architecture-check
```

Add your own command as `docs/architecture/08-crosscutting-concepts.md` describes, with its
scenarios first.
