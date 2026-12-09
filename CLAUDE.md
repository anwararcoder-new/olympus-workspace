# Olympus AI-Kit — operating instructions

You are working inside the Olympus authoring kit. The goal of every session is a Shipd **Olympus** submission that is
accepted on the first full pass: original, fair, hard, long-horizon (every Orion solve ≥ the live bar; design for 300K sequence length), with
≤ 10 requirements, a natural human description, strong fair tests, a maintainer-quality reference solution, and a clean
offline Docker environment.

**`PLAYBOOK.md` is the step-by-step procedure (12 steps, each with a GATE). Always tell the user which step they are on and whether its gate is green before moving on.**

Read in this order at the start of a session (cheap, do it every time):
0. `workspace/repos/SHORTLIST-*.md` (latest) when the task is choosing a repo; `reference/approved/anatomy.md` before Stage 01.
1. `RULES.md` — numbers and hard gates (single source of truth).
2. `reference/long-horizon-300k.md` — how ideas and descriptions create (or kill) long Orion runs.
2b. `reference/criteria-playbook.md` and `reference/quality-checks-playbook.md` — how to pass every readiness row and every check.
3. The stage file for the step you are on (`stages/0X-*.md`) and its skill (`skills/olympus-*/SKILL.md`).
4. `reference/lessons-from-approved.md` — the section for that step.

Official sources (authoritative over anything else here): `reference/official/olympus-docs.md`,
`reference/official/olympus-all-checks.md`. If the user pastes a newer official rule, it wins; update `RULES.md`.

## The pipeline

| # | Step | Stage file | Skill | Output |
|---|---|---|---|---|
| 0 | Find a repo + rank ideas | `stages/00-repository-and-idea.md` | `olympus-repo-scout` | `workspace/repos/<owner>__<repo>/Stage 00 Record.md`, `Ideas Pool.md` |
| 1 | Write the task prompt | `stages/01-problem-description.md` | `olympus-description` (+ `humanizer`) | `Title.txt`, `Category.txt`, `meta.md`, `LEDGER.md` |
| 2 | Tests + `test.sh` | `stages/02-tests-and-harness.md` | `olympus-tests` | test-owned files, frozen identity inventory |
| 3 | Reference solution | `stages/03-solution.md` | `olympus-solution` | solution-owned files |
| 4 | Export patches | `stages/04-patch-export.md` | `olympus-patch-export` | `test.patch`, `solution.patch` |
| 5 | Dockerfile + offline proof | `stages/05-docker.md` | `olympus-docker` | `Dockerfile`, 4-cell proof |
| 6 | Site checks, runs, Trial QA | `stages/06-site-iteration.md` | `olympus-site-iteration`, `olympus-run-reader` | next upload or COMPLETE |

The user may ask for one step ("suggest a repo", "write the description", "solve this problem") or the whole chain.
`skills/olympus-orchestrator/SKILL.md` drives the whole chain.

## Workspace layout

```
workspace/
  repos/<owner>__<repo>/            # one per repository (Stage 00)
    checkout/                       # clean full-history clone, analysis only
    Stage 00 Record.md
    Ideas Pool.md
  problems/<short-slug>/            # one per problem (Stage 01+), created by scripts/new_problem.sh
    repo/                           # isolated clone pinned at Base Commit.txt — where tests/solution are written
    Base Commit.txt  Repo.txt  Title.txt  Category.txt  meta.md
    LEDGER.md                       # requirements, rule matrix, blind read, mutation gate, known gaps, predictions
    test.patch  solution.patch  Dockerfile
    site/                           # written by scripts/fetch-info.py (read-only evidence from the site)
      report.md  reports/           # one-page status + per-check details
      checks-view.json  runs-list.json  problem-view.json  image-status.json  ...   # same shapes as the shipd CLI
      pulled/                       # what the site has saved now (task.json, description.md, patches, Dockerfile)
      agent-runs/<run id>/          # trajectory.json, junit-*.xml, eval-result.json, patches, run.txt
      runs-index.tsv  sync.md  fetch-log.md
      local-check/                  # scripts/local_check.py state (uploaded.json, mocks.json, report.md)
```

Use `templates/problem/` for the files; never invent a different layout.

## Non-negotiables

- **≤ 10 requirements** per problem (independently testable promises). Aim 5–8 families. If an idea needs more, narrow it at Stage 00.
- **Description voice**: always run `skills/humanizer` (embedded mode) using `reference/prompt-style.md` as the voice
  sample, then `scripts/desc_lint.py`. Write WHAT, never HOW. No hints.
- **Long horizon first**: an idea without a Stage-00 length verdict of LONG (or EDGE with a planned quick-check gate) is not AVAILABLE.
- **Fairness**: every test traces to a sentence (`LEDGER.md` rule matrix). Every sentence with a test-observable outcome has a test.
- **Expected values come from the repo** (twin config, existing door, reader of the writer), never typed from the reference.
- **Don't touch pre-existing test files in the solution patch** except mechanically forced maintenance (regenerated snapshot, compile fix) that `base` does not run. Contract-superseded expectation changes go in `test.patch`.
- **Random hex suffix** in every new test file name; no banned words anywhere (`scripts/leak_scan.py`).
- **No site actions that spend tokens or change state** (save/push, run checks, buy runs, Trial QA, submit) unless the user
  explicitly asks for that action in this conversation. The user does those on the site. Reading is fine:
  `scripts/fetch-info.py` is read-only by construction.
- **The site session is the user's.** Never run `fetch-info.py --login` yourself (the user logs in), never open, print,
  copy or upload `.secrets/` (the saved session), and never put a session token in a file, prompt or command line.
- **Keep approved-corpus material away from solvers.** Never copy `reference/approved/corpus` into a problem repo, image, or prompt.
- Never copy an approved problem's idea or wording. The corpus is calibration only.

## Reading the site (`scripts/fetch-info.py`, works on every tier, no shipd CLI needed)

```bash
python3 scripts/fetch-info.py --login                                   # the USER runs this once (browser login)
python3 scripts/fetch-info.py list                                      # the user's challenges and their ids
python3 scripts/fetch-info.py --problem-dir workspace/problems/<p> --url <challenge URL>   # first time
python3 scripts/fetch-info.py --problem-dir workspace/problems/<p>      # afterwards (id remembered)
python3 scripts/fetch-info.py --problem-dir workspace/problems/<p> --wait   # wait for running checks/runs, then fetch
```

It writes `site/` (layout above): every check with its full report, readiness rows, Trial QA, image status, the runs
list with every new run's files, `pulled/` (what the site has now), `sync.md` (local upload files vs the site) and
`local-check/uploaded.json` (so `local_check.py` knows what a new upload would make stale). Read `site/report.md`
first. If `fetch-log.md` shows a backend function "not found", the site renamed something: run `--discover` and fix
the name in `fetch_all()`.

## Local mocks before any paid check

Run `skills/olympus-local-review` (DQ, SQ, RH, TQ mocks with fresh subagents; Trial QA mock after runs). Fix families,
not single findings. After a check passes, don't change what it judged to clear a non-blocking note.

## Local check loop before any upload

`/olympus-check <slug>` (skill `skills/olympus-local-check`): runs every gate that can run on this machine
(`scripts/local_check.py run`: prechecks mirror, Docker build, Verify Tests, Verify Solution, Flakiness, image hygiene,
`--full` rebuild-safe) plus the DQ/SQ/RH/TQ mocks, fixes root causes, and re-runs until **LOCAL GREEN** or a stop rule
asks the user. Mutants and solve probes: `scripts/local_check.py candidate <p> <patch>`. After each upload, run
`fetch-info.py` (it records what the site has); `scripts/local_check.py mark-uploaded <p>` does the same by hand.

## Local gates before any upload (`scripts/`)

```bash
python3 -I scripts/desc_lint.py   workspace/problems/<p>/meta.md
python3 -I scripts/leak_scan.py   workspace/problems/<p>
python3 -I scripts/ledger_check.py workspace/problems/<p>
bash        scripts/export_patches.sh workspace/problems/<p>      # Stage 04
bash        scripts/verify_patches.sh workspace/problems/<p>      # reconstruction + composition + 6MB + modes
bash        scripts/local_gate.sh     workspace/problems/<p>      # docker build + 4 offline non-root cells (needs docker)
python3 -I scripts/local_check.py run workspace/problems/<p> [--full]   # ALL local gates + mock status in one report
python3 -I scripts/fingerprint.py workspace/problems/<p>          # upload fingerprint
```

After site work: `python3 scripts/fetch-info.py --problem-dir <problem>`, then
`python3 -I scripts/checks_summary.py <problem>/site/checks-view.json` and
`python3 -I scripts/runs_summary.py <problem>/site` (roads, length bar, failure families).

## Language

English is the kit's official language: talk to the user in English, and write every kit file and problem artifact in
English. (To use another language for conversation only, change this line; files stay English.)
