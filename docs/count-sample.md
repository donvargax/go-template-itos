# Removing the count sample

The project starts with one example command, `count`, so the layout has something to follow:
the slice `internal/slices/count`, its engine `internal/engine/counting`, the scenarios in
`features/count.feature` and the notes that describe them. Keep it while you learn the layout,
and remove it before your first command so no one maintains a sample.

## Steps

From a clean checkout, run

```sh
git apply tools/count-sample.patch
go mod tidy
mise exec -- anti-slop init
rm tools/count-sample.patch docs/count-sample.md
```

and read `git status` and `git diff`. The patch names every file it touches, and deletes only
the sample's own tracked files, so anything you added beside them stays. It:

1. Edits the files that name the sample: `cmd` (the command and its adapters), its tests,
   `features/steps.go`, `features/cli.feature`, `features/completion.feature`,
   `features/README.md`, `itos-cc.yaml` and the generated `anti-slop.yaml` and
   `.anti-slop/go-arch-lint.yml`, which drop the `count` slice, and the `README.md`, `AGENTS.md`, `MAP.md` and `docs`
   text about it.
2. Deletes the files of `internal/slices/count`, `internal/engine/counting` and
   `features/count.feature`.

`anti-slop init` finds nothing left to change in what the patch wrote, which proves the
generated files match the packages that remain. `go mod tidy` then drops `pgregory.net/rapid` while nothing imports it, and the last line deletes
the patch and this guide. If you changed one of the files the patch names, `git apply` refuses
the whole patch before it touches anything; make its changes by hand, as the patch shows them.

## What is left

`version`, `completion` and the hidden `__complete` command, with every scenario of
`features/cli.feature` and `features/completion.feature` that is not about `count`: the
interrupt scenarios `ID-CLI-14` and `ID-CLI-15` and `ID-COMPL-03` ask for `count` by name, so
they go with it. The import rules in `.golangci.yml` stay: the first engine or slice you add is held by them.

## Check it

```sh
go build ./... && go vet ./... && go mod tidy -diff
go test -mod=readonly -count=1 ./cmd/... ./internal/... ./features
```

Add your own command as `docs/architecture/08-crosscutting-concepts.md` describes, with its
scenarios first.
