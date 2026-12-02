# Keeping decisions and architecture docs true to the code

Status: proposal for the person to decide on. Nothing here is built. Task T-87.

## The call this builds on

Decisions live where they are enforced (the person, 2026-12-01):

- A decision a check can enforce **becomes that check**, with a header giving its why: the
  decision, its date, the person's words and the alternatives rejected.
- The default for every decision is a check. A decision stays a line comment only when no check
  can enforce it, and then the comment says in one line why not. Those are the exceptions.
  A long list of exceptions means the work is not done.
- A decision enforced with its reasons beside it needs no ADR. There is no decision folder.
- A generated index lists every decision.
- No program is copied into `tools/`. Generic tooling is an upstream tool, or a command in
  anti-slop (lint and checks) or itos-cc (measurements). `anti-slop init` configures the checks
  of any Go project; layout-specific values are flags or detected, never hard-wired.

## Smallest version that works

Ship these four things, in this order. Everything else in this file comes later.

1. **A header format** (below) and `anti-slop decisions`, a command that finds every header and
   writes `docs/architecture/09-architecture-decisions.md`. CI regenerates it and runs
   `git diff --exit-code`.
2. **Move the twelve decisions that already have a check** (table below) into headers on those
   checks. Delete `docs/decisions/` and its README. This part needs no new check.
3. **Generate section 5 (building blocks)** from `go-arch-lint`'s config and `go list -json`.
4. **Drop `MAP.md`'s hand-kept entries** for a generated list of package comments.

Later, one at a time: the runtime view from the scenarios, deployment from the release
configuration, and the config checks (conftest) that hold decisions 15 and 17.

## 1. The decisions

17 records in go/cli's `docs/decisions/`. Result: **12 become a check header, 5 are dropped,
0 stay as a line comment.** The exception count is zero.

| # | Decision | Becomes | Where, and the check | Why this and not a comment |
| --- | --- | --- | --- | --- |
| 0001 | Non-cumulative flags accepted once | Check header | The scenario in `features/cli.feature` that repeats `--json --no-json` and expects the usage exit (existing; confirm the scenario exists, add it if not) | A scenario fails when the rule breaks |
| 0002 | Quality policy inherited through itos init | Dropped | Superseded by 0010 | No longer true |
| 0003 | Every question asked and recorded on main | Dropped | It is how the template's own itos work runs, not a property of the code. Questions live in itos's registry; with no decision folder the numbering clash it solved is gone | Not a fact about the code or a made project |
| 0004 | New task id one above the highest | Dropped | Superseded by 0005 | No longer true |
| 0005 | Item ids minted by itos | Dropped | itos refuses an id it did not mint. Its own check and its own header, in itos | Enforced upstream, not here |
| 0006 | Shared domain behind ports | Dropped | Superseded by 0011 | No longer true |
| 0007 | `context.Context`: cancellation only, first parameter, never a field | Check header | `.golangci.yml`, three rules: revive `context-as-argument`, the `containedctx` linter, and forbidigo on `context.WithValue` (all exist in golangci-lint; the first is on already or one line away) | Lint refuses all three halves |
| 0008 | Interrupt exits 130, says so once, second interrupt ends at once | Check header | The `@binary-only` interrupt scenario (`features/interrupt_test.go`) and the unit test of `internal/cli/interrupt.go` (existing) | The test fails on any other exit code |
| 0009 | Template is AGPL-3.0 with a made-project permission | Check header | `itos-template.yaml`'s `checks`: a step that fails unless `LICENSE` is the AGPL text and `LICENSE.project` the MIT text. `reuse lint` is the prior art; a `cmp` against the SPDX text is the smallest form (to come) | A render with the wrong licence fails |
| 0010 | A made project needs no itos | Check header | `itos-template.yaml` `checks`: the render has no `itos.yaml`, `tasks/` or `itos-policy.yaml`, and `AGENTS.md` names no itos command (`test ! -e` and `grep -L`; to come) | A render with itos files fails |
| 0011 | Engines and slices under default-deny rules | Check header | `.go-arch-lint.yml` (replaces `tools/architecture`) plus the depguard roles in `.golangci.yml` (existing today as `architecture-check`) | The graph check refuses the import |
| 0012 | Build on the kong fork | Check header | `.golangci.yml` depguard rule denying `github.com/alecthomas/kong`, message "import github.com/donvargax/kong" (to come, one rule). The retire condition becomes a nightly step that fails when the upstream module exports `Suggest` and typed parse errors | Lint refuses the wrong import; the nightly tells us when to retire it |
| 0013 | itos-cc's exit codes, precedence and problem shape | Check header | The `Precedence` unit test in `internal/cli` and the scenarios that assert each code (existing) | Tests fail on a changed code |
| 0014 | Scenarios run in process locally, the binary in CI | Check header | `TestEveryPortIsBoundOnDiskAndInProcess` (existing), plus a CI step that fails when the binary driver ran no scenario. Today `TestFeatures` logs and passes when the variable is unset, which is a gap this closes (to come) | The test fails when a port is bound in one driver only |
| 0015 | A push judges, a nightly explores, one `nightly-red` issue | Check header | A conftest policy over `.github/workflows/*.yml`: `ci.yml` has no `schedule`, `nightly.yml` has one, the report job `needs` every other job (to come; the largest piece, so last) | A workflow that drifts from the shape fails |
| 0016 | Release version from Conventional Commit headers, attested and verified | Check header | The tests of the release-version tool (existing) and the release workflow's `gh attestation verify` step, which fails the release before publishing (existing) | Both fail loudly |
| 0017 | Container image through ko, off by default, pinned | Check header | `goreleaser check` (existing) plus one conftest or `yq` assertion that `kos[].skip` is set and `base_image` carries `@sha256:` (to come) | The assertion fails when the default or the pin changes |

Notes on the table:

- **0012 and go.mod.** The call named a note beside go.mod's `replace`. Decision 12 was
  corrected to import the fork by its own path, so go.mod has a `require` and no `replace`. A
  depguard rule is the stronger home: it refuses the upstream import, and Renovate and
  `go mod tidy -diff` already hold the pin.
- **Where a check is only partly a check.** 0014 and 0015 are the weakest rows. If the person
  judges the nightly tripwire (0012) or the workflow policy (0015) not worth building, those two
  fall back to a line comment at the line they govern, each saying "no check holds this because
  it would cost more than the rule is worth". That would make the exception count two. I do not
  recommend it.
- **The records' own text.** Each record's "considered options" and "decision outcome" go into
  the header's `rejected` and `said`. "Consequences" mostly restate the change and are not
  carried over. Nothing is lost that git does not keep: the records stay in history.

## 2. The header

One format, read by one tool, written in whatever comment syntax the file has (`//`, `#`,
Gherkin's `#`). It is a block of consecutive comment lines that starts with `decision:`.

```go
// decision: exit-codes
// date: 2026-11-23
// said: itos-cc's codes, the migration plan approved by the person
// why: scripts and shells already read 2, 3 and 70; a problem carries a stable rule
// rejected: keep 0, 1, 2, 3, 70, 75 and 130
// enforced-by: TestPrecedence, features/cli.feature
```

- `decision` is a short slug and the decision's name in the index. `date` and `said` are the
  person's call. `why` is one line. `rejected` lists the alternatives. `enforced-by` names the
  check, so the index shows what holds each decision.
- **Why a marker.** Comments here hold only what a tool reads. anti-slop's `comments` command
  already reports Go comments no tool reads. A `decision:` block is read by the index generator,
  so it is not slop and needs no exception to that rule. Go's own convention for tool-read
  comments is the same idea (`//go:generate`, `//sumtype:decl`, `//nolint`).
- **A line comment is the same block** with `enforced-by: none` and a mandatory `why-no-check:`
  line. The generator fails on `none` without it, and prints the count of such blocks. That is the
  exception count, visible in every run.
- `anti-slop decisions` checks every block has its fields, that every `enforced-by` target
  exists, and that two blocks do not share a slug. It writes the index sorted by date. It is a
  new anti-slop command; nothing here is written in `tools/`.

Prior art for the format: MADR and adr-tools keep a folder of files. log4brains builds a site
from the same folder. None puts the decision on the check. I found no upstream tool that reads
decisions from comments, so the reader is the one new command this plan asks for.

## 3. The architecture document, section by section

Lean arc42: one file per section, a section only when it has content.

| arc42 section | Today | Proposal | Generated from |
| --- | --- | --- | --- |
| 1 Introduction and goals | Stub on go/cli | Hand-written, 10 lines: purpose, who for | Intent; nothing can derive it |
| 2 Constraints | Stub | Hand-written, 10 lines, each with its source | Intent. Where a constraint is a check, link its header instead of restating it |
| 3 Context and scope | None | None until the project has an outside interface worth drawing | n/a |
| 4 Solution strategy | Prose and a Mermaid graph written by hand | Keep the prose short (the three rules: domain owns behaviour, ports, slices). Drop the hand-drawn graph, since section 5 now has the real one | n/a |
| 5 Building block view | Hand-written table of 9 rows | Generated Mermaid graph and table: the blocks and their allowed imports from `.go-arch-lint.yml`, each block's package comment from `go list -json` (`Doc`) | go-arch-lint config and `go list -json` |
| 6 Runtime view | None | Generated: one section per feature file, the scenario titles in order, with steps in a collapsed list | `features/*.feature`, read by godog's `gherkin` library or `godog --format=pretty --dry-run` |
| 7 Deployment view | None | Generated: targets, archives, image on or off, from the release config | `.goreleaser.yaml` (`goreleaser check` validates; `yq` reads) and `release.yml` |
| 8 Crosscutting concepts | Hand-written, about 200 lines | Replace with the decisions index plus the package list. What remains is prose about ports, OS as a value and the testing model; most of that is already a decision header, so it moves there | The generated index |
| 9 Decisions | Hand-kept list, one line per record | Generated index of every `decision:` block, with its check and its date | `anti-slop decisions` |
| 10 Quality requirements | None | The check list: each CI step and what it holds, generated from `ci.yml` | `.github/workflows/ci.yml` |
| 11 Risks and debt | None | Hand-written, short, or open issues labelled `debt` | Intent |
| 12 Glossary | None | Skip until a term is needed | n/a |

Hand-written, kept short: sections 1, 2, 4 and 11. Everything else is generated or gone.

**What the generator draws.** `go-arch-lint graph` writes an SVG only, so it cannot feed a
Mermaid block. The smallest honest route is `go-arch-lint`'s config as the source of the blocks
and arrows, and a short anti-slop command (`anti-slop architecture`) that reads that config and
`go list -json` and writes Mermaid. If the person prefers an image, `go-arch-lint graph` output
is committed and diffed instead; an SVG diffs poorly, so I do not recommend it.

## 4. The CI check

One CI step regenerates every generated file and fails on any difference:

```sh
mise run docs        # runs the generators below
git diff --exit-code -- docs/ MAP.md
```

The generators, each an upstream tool or a named command:

| Piece | Tool | Upstream | Licence | Maintained |
| --- | --- | --- | --- | --- |
| Run tasks and pin every tool | mise, with `mise.lock` (checksums) | jdx/mise | MIT | Yes, pushed 2026-12-02 |
| Import rules and the graph | go-arch-lint | fe3dback/go-arch-lint | MIT | Yes, v1.19.3 on 2026-11-28 |
| Package list and doc strings | `go list -json` | the Go toolchain | BSD-3-Clause | Yes |
| Lint, including depguard and revive rules | golangci-lint | golangci/golangci-lint | GPL-3.0 | Yes, pushed 2026-12-01 |
| Run each check and report on the diff | reviewdog | reviewdog/reviewdog | MIT | Yes, v0.21.3 on 2026-11-07 |
| Scenario text for the runtime view | godog and its Gherkin parser | cucumber/godog | MIT | Yes, v0.16.0 on 2026-07-31; this template already uses it |
| Config assertions on workflows and goreleaser | conftest (OPA Rego) | open-policy-agent/conftest | Apache-2.0 | Yes, pushed 2026-11-30 |
| Small reads of YAML | yq | mikefarah/yq | MIT | Yes, pushed 2026-11-27 |
| Diagrams in Markdown | Mermaid, rendered by GitHub | mermaid-js/mermaid | MIT | Yes |
| The index and Mermaid writers | `anti-slop decisions`, `anti-slop architecture` | donvargaxdev/anti-slop | the owner's | The owner's; both commands are new |
| The no-difference test | `git diff --exit-code` | Git | GPL-2.0 | Yes |

Looked at and not chosen:

| Tool | Upstream | Licence | Why not |
| --- | --- | --- | --- |
| gomarkdoc | princjef/gomarkdoc | MIT | Last push 2024-07-16. `go list -json` gives the same doc strings |
| log4brains | thomvaill/log4brains | Apache-2.0 | Last push 2024-12-17; needs a decision folder, which the call removes |
| adr-tools, adr-log | npryce/adr-tools, adr/adr-log | no licence detected, MIT | Last pushes 2024-04 and 2023-01; same folder model |
| arch-go | arch-go/arch-go | MIT | Alive (2026-11-24) but go-arch-lint's config is the closer fit to a default-deny layer map. Equivalent if the person prefers it |
| ArchUnit | TNG/ArchUnit | Apache-2.0 | The prior art for fitness functions in Java. Not usable on Go |
| Structurizr | structurizr/structurizr | Apache-2.0 | Models the whole system by hand in its own language, which is a second source of truth |
| goda | loov/goda | MIT | Draws package graphs; go-arch-lint already reads the same graph and holds the rules |
| golines | segmentio/golines | MIT | Archived |

How this follows the prior art. Building Evolutionary Architectures (Ford, Parsons and Kua) calls
a check that holds an architectural property a fitness function, and wants it automated and run
on every change. Each row of section 1 is one. The generated docs are a second kind: a check
that the document equals what the code says.

**Unverified, to settle in a spike before building.** go-arch-lint's docs say components accept
globs and that each lists what it may depend on. I have not run it against this layout, so I
cannot say yet whether it can express "no slice imports another slice", "test support is never
linked into the binary", or "a `//nolint` of depguard is refused". If it cannot, the rules it
cannot hold stay as depguard rules or become one anti-slop check, not code in `tools/`.

## 5. MAP.md

Recommendation: **generate it, from package comments, and shorten it to one line per package.**

- Each entry names where to start, the fake and the test command. Where to start is the package's
  own `doc.go` first line. The fake is the port's `porttest` package. The test command is
  `go test ./<path>/...`. All three are derivable.
- The generator is `anti-slop`'s, written as `anti-slop map`, so it works for any Go project and
  takes the roots as flags, not from this template's layout.
- The part that is not derivable (a workflow, a release, a nightly) goes in the file's own header
  comment, found the same way.
- If the person would rather not build `anti-slop map`: drop `MAP.md`, and make `go doc ./...`
  the map. Agents read the same package comments either way. I recommend the generated file,
  because AGENTS.md sends every session to it first.

## 6. What the template ships and what `anti-slop init` configures

| Item | The template ships | `anti-slop init` configures |
| --- | --- | --- |
| The skeleton: `cmd`, `internal/engine`, `internal/slices`, `internal/cli`, `features` | Yes | No |
| `.go-arch-lint.yml` | Yes: the engines-and-slices map | The file's shape, with the layout passed as flags or detected from `go list`. An empty project gets a minimal one |
| `.golangci.yml` with depguard, forbidigo, revive, containedctx | The rules specific to this layout and its decisions (kong fork, `runtime.GOOS`) | The common set: standard linters, nolintlint, gosec, revive's context rules |
| `mise.toml` and `mise.lock` | Pins the tools the template's gates use | Adds the tools init configures, to the same file |
| Git hooks | No | Yes, through Git's config-based hooks (`core.hooksPath` or `hook.<name>.command`), no hook manager |
| reviewdog as the runner in CI | The workflow that calls it | The reviewdog config that wraps each check |
| Header format and `anti-slop decisions` | The headers on this template's own checks | The command and the CI regeneration step |
| Generated docs and the CI regeneration step | The generated files and the step | The step, for a project with its own layout |
| `.goreleaser.yaml`, `release.yml`, release tools | Yes: release is the template's | No |
| Conftest policies for workflows and goreleaser | Yes (decisions 15 and 17 are the template's) | No |
| Licence text and its check | Yes | No |

Rule: anything layout-specific is a flag or detected, never hard-wired in `anti-slop init`. The
template owns the skeleton and the release tooling. Review checks are a pinned tool in CI, not
a checklist an agent follows.

## 7. Where today's text contradicts the call

| Where | Says | Needs |
| --- | --- | --- |
| `docs/engineering.md`, TigerStyle bullet | "Here code explains itself, tests carry the why, and decisions go in decision records" | Replace: decisions are headers on the checks that enforce them |
| `docs/engineering.md`, agent rules paragraph | Lasting design reasons go "beside the scenario, task, package or decision" | Drop "or decision"; a decision is the header beside its check |
| `docs/decisions/` and its README (`itos decision record` writes it) | A folder of records and a list between markers | Delete. itos's `decision record` is not used here; if it stays for other projects that is itos's call |
| `docs/architecture/09-architecture-decisions.md` | Hand-kept, one line per record | Generated index |
| `docs/architecture/04, 05, 08` | Cite "decision 7", "decision 11" and the like about 11 times | Cite the slug, linked from the index |
| Comments across go/cli | About 100 mentions of "decision N", plus long harvest comments in `.golangci.yml` | Rewrite to the slug of the header they cite. A harvest comment AGENTS.md says to preserve stays: it names a licence source, which is a notice, and `anti-slop comments` must read it as one |
| `TEMPLATE.md`, branches section | "takes the questions and decision records whole" in a merge | No decision records to merge; the ledger merge is unchanged |
| The comment rule ("a comment holds only what a tool reads") | Today's `comments` check reports a comment no tool reads | The `decision:` block is read by `anti-slop decisions`, so it needs no exception, only that `comments` knows the marker. An exception would be needed only if the person wants free-text decision comments |
| `tools/architecture`, `tools/bin/*` on go/cli | Programs written and kept in this repository: the architecture check, release-version, release-notes, notices, pinned, pre-commit-check | Against the 2026-11-29 call. Out of scope here, but replacing `tools/architecture` with go-arch-lint is step 3 of the smallest version, and the rest is a list for the person |

## 8. Questions for the person

Each has one recommendation.

1. **Header format.** Is the `decision:` block in section 2 right, or should the marker be a
   different word or the fields different? Recommend: as written, and call the keys `said` and
   `why-no-check`.
2. **Zero exceptions.** Do you accept building two checks only to keep the exception count at
   zero: the nightly tripwire for the kong fork (0012) and the workflow policy for 0015? Recommend:
   yes. Both are small, and a decision without a check is the thing this plan exists to remove.
3. **Layer rules.** Do you accept a spike of go-arch-lint against this layout before step 3, and
   fall back to arch-go or depguard-only for what it cannot hold? Recommend: yes, spike first.
4. **Mermaid.** Should `anti-slop architecture` write Mermaid from go-arch-lint's config, or do
   you want go-arch-lint's SVG? Recommend: Mermaid; it diffs and GitHub renders it.
5. **MAP.md.** Generate it with `anti-slop map`, or drop it for `go doc`? Recommend: generate it.
6. **Runtime view.** Generate section 6 from the feature files now, or leave it out until a
   project asks? Recommend: leave it out of the first version; it is not drift-prone yet, since
   the feature files are already the spec.
7. **Tools in `tools/`.** Do you want the remaining programs under `tools/bin` on the list for
   replacement by upstream tools or anti-slop and itos-cc commands (section 7, last row)?
   Recommend: yes, as a separate task after this one.
8. **mise versus `tools/bin/pinned`.** The template pins tools today with its own launcher.
   Replace it with mise and `mise.lock` as the call says? Recommend: yes, in step 3, because
   `pinned` is a program in `tools/`.
9. **Order.** Smallest version first, as in the top of this file? Recommend: yes. Steps 1 and 2
   are useful alone and need no new check.
