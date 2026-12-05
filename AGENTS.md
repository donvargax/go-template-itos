# Working rules

If `TEMPLATE.md` exists, read it first: it holds what only this repository's own development
needs.

This project is a Go module with a private counting example: a domain counting lines and words
through a Files port, a read-only disk adapter and an in-memory fake. It has no command line.

Where to start in each part of the code is in `MAP.md`. Read it first, then the architecture
document's sections 1, 2 and 9: `docs/architecture/01-introduction-and-goals.md`,
`docs/architecture/02-architecture-constraints.md` and
`docs/architecture/09-architecture-decisions.md`, which indexes the decision records. Before
changing code, read sections 4, 5 and 8 too: `04-solution-strategy.md`,
`05-building-block-view.md` and `08-crosscutting-concepts.md`.
Shared design, testing and dependency rules are in `docs/engineering.md`. They apply to every
stack and interface; stack and feature guides add only what is specific to them.
Go's packages, boundary lists, tests and quality checks are in `docs/go.md`.
Rules for any configuration file a project owns are in `docs/CONFIG.md`.

Do the work yourself and start no other agents.

## Project tooling

The project owner settled these rules on 2026-12-05.

- “ok agreed on mise being the task runner, record it” — Use mise as the task entry point.
  Define `test`, `lint`, `coverage` and `dev` as one-line tasks in `mise.toml` in every
  project. In JavaScript projects, keep the scripts in `package.json` and have
  the mise tasks call them. Do not add a Makefile, just or Task.
- “yaml > jsonc > json” — Use YAML where the tool reads it, then JSONC where it accepts
  comments, then JSON. Keep `package.json` in JSON.
- “also agreed on keeping anti-slop and itos-cc separate” — itos-cc measures the code.
  anti-slop configures projects and enforces rules. Its `init` command pins and configures itos-cc.

## Adding checks

- Before proposing a check, try the closest rule in an upstream linter or maintained tool.
  Name the rule, the configuration you tried and a case it still misses.
- Pin the upstream tool or add the missing behavior to a maintained shared tool. A new
  program under `tools/` requires a decision record naming the upstream options you tried
  and why none fits.
- Run a new check in report-only mode first. Review what it catches and what it flags in
  error before making it block a commit or pull request.

## Changes and commits

- Specify behavior before building it. When a public entry point and its scenario runner exist,
  features and fixes follow their scenarios, with the failing steps committed first and the
  scenarios kept pending until then. Never add unspecified behavior or bend a scenario to fit
  the code. Until there is an entry point, work is a checked task.
- Write each commit header as a Conventional Commit, `type: subject`, because the release
  reads them. The body says what changed and why.
- Read `git status --short` before staging. Stage only explicit file paths: never a whole
  folder, `.`, `git add -A` or `git add -u`. Untracked files you did not make are someone
  else's work in progress.
- Never bypass hooks, force-push or rewrite published history. Never pipe a commit or push.
- Run slow gates through their configured hooks and CI, not by hand before committing. Fix a
  valid check's failure in the work, never by weakening the check. Stop on a wrong gate.

## Code boundaries

- Keep thin entry points over domain-owned behavior through ports. The domain knows no UI,
  filesystem implementation, JSON or exit codes.
- Model stateful logic as an explicit state machine; see `docs/engineering.md`.
- Test with fakes, never mocks, and give each port a contract suite that holds its fake and
  its adapters to the same behavior.
- Code differing by OS takes the OS as a value. Build tags hold only a call unavailable on one
  OS, with no mutation site; never branch on `runtime.GOOS` inside logic.
- Look for an existing library before building what one likely solves; settle the choice in
  the spec. The count example uses Go's standard-library whitespace tokenization, not a custom
  word parser.
- The additive counting property uses newline-terminated pieces. Arbitrary concatenation can
  join words and is not additive.
- Treat every input as hostile: a file, a flag, an environment variable, a path or a checkout.
- No credentials in fixtures, logs or committed files. Go vulnerability checks are not
  credential scans; the pinned gitleaks is, `mise exec -- gitleaks dir . --redact`.
- Preserve third-party license notices, `CONTRIBUTORS.md` and the comments naming where
  harvested code came from. The project's license does not change its dependencies' licenses.

## Finishing

A change is done when its pushed head is green in CI. Mutation runs are `--report-only`: the
push and the nightly report survivors and uncovered lines for a later review and fail on nothing
else, so nobody repairs them per push. Write a test for code that no test reaches; the exception
list in `itos-cc.yaml` stays as it is, and only a truly equivalent mutant may be added to it,
with a reason for the person to review. Never reshape code merely to remove mutation sites,
hand-edit generated evidence or copy another project's mutation cache.
