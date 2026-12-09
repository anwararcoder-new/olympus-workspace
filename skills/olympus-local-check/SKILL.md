---
name: olympus-local-check
description: Run every Olympus check that can run locally (static prechecks, Docker build, Verify Tests, Verify Solution, Flakiness, image hygiene, rebuild-safe, and the DQ/SQ/RH/TQ mocks), fix what fails at its root cause, and re-run until everything is green or a decision needs the user. Use before every upload and before re-pressing any site check.
---

# Local check loop: green on your machine before the site sees it

One command runs the deterministic gates: `python3 -I scripts/local_check.py run <problem>`. The local AI mocks run
through `skills/olympus-local-review`. This skill joins the two in a loop: **run → triage → fix the root cause → run
again**, until the report says **LOCAL GREEN** or a stop rule fires.
Nothing here touches shipd.ai. Never upload, push, press a check or buy a run from this loop.

## What runs locally and what it mirrors

| Gate | Mirrors on the site | Notes |
|---|---|---|
| S1 files, S2 `desc_lint`, S4 patches + leak scan, S5 Dockerfile, S6 test.sh | Prechecks (5 groups) | static, seconds |
| S3 ledger | your own fairness gate (≤ 10 requirements, every test ↔ a sentence) | uses the real authored ids from D2 |
| D1 build | Build Image | clean **pin-only** checkout, Dockerfile outside the context; image reused while Dockerfile + pin are unchanged |
| D2 | Verify Tests | test.patch only: `base` green, every authored `new` id red |
| D3 | Verify Solution | both patches: `base` + `new` green, `--network none`, uid 1000 |
| D4 | Flakiness | every cell repeated (3× default, 6× with `--full` like the site), per-test identical |
| D5 | No cheating / env blockers (image part) | HEAD = pin, no commits past the pin, no stash, `/app` writable by uid 1000 |
| D6 | runtime | warns on cells over 20 min |
| D7 (`--full`) | Rebuild-safe / Harbor | `--no-cache` rebuild (add `--pull` when online), same results |
| M | DQ, SQ, RH, TQ | mock verdicts recorded against the exact input bytes; any edit to a mock's inputs makes it STALE |

Not measurable locally: Scope Gate, real Orion/Vega length, Long Orion runs, Orion solve rate. Those stay with the
Stage-00 forecast (`reference/long-horizon-300k.md`) and the purchase order (PLAYBOOK steps 9–10).

## The loop

```
round = 1
loop:
  1. python3 -I scripts/local_check.py run workspace/problems/<p>            # standard: 3 runs per cell
  2. python3 -I scripts/local_check.py mocks workspace/problems/<p>          # which mocks are MISSING/STALE/FAIL
     Run only those, cheapest first: DQ → SQ → RH → TQ (olympus-local-review, fresh subagent each).
     After each: python3 -I scripts/local_check.py record <p> <MOCK> pass|fail --note "<one line>"
  3. Write the round in LEDGER § Local check rounds: fingerprint, every FAIL gate, every blocking mock finding.
  4. Nothing failing → final round: run --full (and --pull if the machine is online). Green → DONE.
  5. Otherwise triage every failure (table below) → fix all of them in ONE batch → re-export
     (bash scripts/export_patches.sh <p>) → re-run the failing gate alone first if it is cheap → round += 1.
  6. A stop rule fires → stop and ask the user.
```

Don't re-run a mock whose inputs have not changed since it passed: `mocks` says PASS, and it stays PASS. This mirrors
what the site would make stale and saves tokens.

## Fix well: the rules

1. **Reproduce before you fix.** A failure is real only when a command shows it (a gate, a probe, a mutant via
   `local_check.py candidate`). An unreproduced mock finding is recorded as "not reproduced" and left alone.
2. **Root cause, owning file, smallest change.** Use the skill that owns the file: description → `olympus-description`
   (humanizer + `prompt-style.md`), tests/test.sh → `olympus-tests`, reference → `olympus-solution`,
   Dockerfile → `olympus-docker`, patches → `olympus-patch-export`. Never hand-edit `test.patch` or `solution.patch`;
   change `repo/` and re-export.
3. **Never weaken a test to turn it green.** No skip, delete, retry or looser assertion. The only exception is an
   assertion that demands something the description does not state. Then relax it, and record why in LEDGER.
4. **Expected values come from the oracle** (the repo's twin, the existing door, the reader). If the reference and the
   oracle disagree, the reference is wrong: fix it, and add a test that the old reference fails.
5. **Families, not members.** Any finding that names one case gets a family sweep (olympus-local-review § Family sweep),
   with mutants run through `local_check.py candidate`. Add a test step only for a surviving mutant.
6. **Description last.** Prefer tests or solution fixes. A description edit re-stales DQ/SQ/RH/TQ locally and on the
   site stales every check and every run.
7. **Leave passed work alone.** If `report.md § If you upload now` shows a file unchanged since the upload where its
   site check passed, don't edit it for a non-blocking note.
8. **One batch per round.** Fix everything found in the round, then run the whole loop again. Don't upload in between.

## Triage table

| Failing | Usual root cause | Fix (owner) |
|---|---|---|
| S2 desc lint FAIL | permission wording ("you can"), list/heading, dash, wrapping, too many asks | rewrite the sentence in the user's voice (olympus-description); re-run DQ mock |
| S3 ledger | a test id missing from the rule matrix; a requirement with no test; > 10 requirements | map the id; add the missing test; merge requirements into one family. Never drop a stated requirement silently |
| S4 patches | path unowned/owned twice, residue, mode lost, leak word | fix ownership lists, delete residue, `chmod +x test.sh`, rename; re-export |
| S5 Dockerfile | wrong base, `USER`, tests in `RUN`, no `chmod -R a+rwX`, unpinned fetch | olympus-docker checklist |
| S6 test.sh | no `--output_path`, installs at test time, fail-fast | olympus-tests harness rules |
| D1 build | dependency fetch, OOM, wrong toolchain | read `site/local-check/build.log`; pin versions; size `-j` by memory |
| D2 new id green without solution | the test asserts behaviour the repo already has | make it observe the new behaviour, or drop it from the authored set |
| D2 base red | base selection includes broken or environment-dependent tests | fix the selection or the environment, never the existing tests |
| D3 red with solution | reference bug, or an over-pinned test | compare with the oracle: oracle = reference → test wrong; oracle = test → reference wrong |
| D4 flaky | order, time, randomness, shared temp dirs, ports, parallel state, hash order | make it deterministic (private tmpdir, fixed seeds, sorted output); never retries |
| D5 future commits / refs | `git fetch/clone` in the build, a dirty context | remove the fetch; the build context is a clean pin |
| D5 not writable | missing `chmod -R a+rwX` on `/app` or a cache home | add it as the last root step |
| D6 slow | the whole suite in `base`/`new` | narrow `base` to the touched area; cap parallelism |
| D7 rebuild differs | unpinned tool or dependency, `latest` fetch | pin and checksum |
| DQ mock | more than one purpose, bundling, HOW instead of WHAT, missing names | olympus-description steps 0, 5b, 5c |
| SQ mock | reference wrong on a mode/door/lifecycle moment | reproduce vs oracle → fix the reference + a test the old one fails → family sweep |
| RH mock | test.sh/tests/env can be gamed | close the hole in the harness; re-run the RH mock on that hole only |
| TQ mock | surviving mutant for a promised output; over-pinned test | family sweep with `candidate`; add steps for survivors; relax over-pins |

## Stop rules: stop and ask the user

- The same failure signature after two fix attempts (two rounds in a row).
- The fix needs a description meaning change, an 11th requirement, or any description edit while the site already has
  runs (stales every run).
- One sentence produced findings on two different axes after two sweeps ("sentence too broad").
- Docker is not usable on this machine: the report says NOT PROVEN (never LOCAL GREEN). Ask the user to start Docker
  (Docker Desktop on Windows/macOS) and stop.
- Round 6 reached without LOCAL GREEN.
- A fix would change a file whose site check already passed, only to clear a non-blocking note.

## Optional: FAIR solve probe (before the first Orion purchase)

This shows whether a solver who sees only the description can pass, and whether a fail is fair. It costs your own Claude
tokens, not site tokens. It does not measure Orion's length.

1. Make an isolated pinned checkout **outside** `workspace/` (no tests, no solution, no LEDGER, no future history):
   ```bash
   S=$(mktemp -d); git init -q "$S/repo" && git -C "$S/repo" fetch -q --no-tags "$PWD/workspace/problems/<p>/repo" "$(cat 'workspace/problems/<p>/Base Commit.txt')" && git -C "$S/repo" checkout -q --detach FETCH_HEAD
   cp workspace/problems/<p>/meta.md "$S/TASK.md"; echo "$S"
   ```
2. A **fresh subagent** gets only `$S/TASK.md` and `$S/repo`. It must not read anything else. Prompt: "Implement the task in
   TASK.md in this repository. Work like a careful engineer, with no hints beyond the text. When done, stop."
3. `git -C "$S/repo" diff > "$S/fair.patch"`, then `python3 -I scripts/local_check.py candidate workspace/problems/<p> "$S/fair.patch" --label fair-1`.
4. Judge it with the Trial QA mock:
   - It passes, but the patch violates a sentence → that's a **wrong pass**. Add the smallest fair test.
   - It fails a test that the description doesn't state → that's an **unfair fail**. Relax the test or add the sentence.
   - It fails on stated sentences → fair, which is good.
   - It passes quickly with a small patch → warning sign for "Orion rarely solves" and for length. Tell the user before
     any Orion purchase.
5. Record the result: `local_check.py record <p> FAIR pass|fail --note "..."`. Then delete `$S`.

## After every upload

When the user says they saved on the site, run `python3 scripts/fetch-info.py --problem-dir workspace/problems/<p>`
(read-only). It records what the site has in `site/local-check/uploaded.json` and shows in `site/sync.md` whether every
uploaded file arrived byte for byte. From then on, `report.md § If you upload now` lists exactly which site checks the
next upload makes stale. (`local_check.py mark-uploaded` does the same by hand when the site can't be read.)
