---
name: olympus-tests
description: Write the hidden test suite and the root test.sh harness for an Olympus problem (Stage 02) - fair, deterministic, repo-native, random-hash file names, rule matrix to the description, base green / new red. Use for Stage 02 and for Test Quality, Verify Tests, Flakiness or Reward Hacking findings.
---

# Hidden tests and test.sh (Stage 02)

Rules: `stages/02-tests-and-harness.md`, `RULES.md` §2, `reference/lessons-from-approved.md` §C,
official T1–T8 in `reference/official/olympus-docs.md` §05.

## Workflow

1. **Rule matrix first** — in `LEDGER.md` § Rule matrix, one row per test: test id · requirement R# · exact sentence
   fragment · oracle · base-red reason · wrong implementation it kills. `scripts/ledger_check.py` enforces that every
   authored test id appears here and every R# has ≥ 1 test.
2. **File names** — every new test file/dir carries the problem's hex suffix from `TEST_HASH` (created by
   `new_problem.sh`), e.g. `ForkResource<HASH>Test.java`, `range_patterns_<hash>.rs`, `sortlimit_<hash>_test.go`,
   `tests/<area>_<hash>/`. Never `challenge`, `quest`, `olympus`, `shipd`, `datacurve`, `hidden`.
3. **Oracles from the repo** — a `'both'` twin, Basic vs Full, the existing door vs the new door, the reader of the
   writer, a native resource that always had the config. Hand-typed literals only where the description fixes them.
4. **Assertions** — public outcomes only; exact bounds (no slack); error *type/class/code*, not prose, unless the text
   or repo fixes the prose; negative cases first prove the surface was reached; pair each rejection with a nearby accepted case.
5. **Isolation** — new tests compiled/collected only in `new` (build tag, separate dir, separate test task, or `base`
   stashes the new file). `base` must never fail just because new tests exist.
6. **test.sh** — start from `templates/test-sh/test.sh.template` and the language block in `templates/test-sh/`.
   Required: arg parsing (any order, `--output_path=` form), absolute output path, fresh report (delete stale first),
   zero-tests guard, every declared new test reported (missing → failure entry with real log tail), exit status
   preserved, no fail-fast, no installs, offline env vars, memory-aware parallelism, `base` skips by exact name only
   tests that need network/wall-clock with a comment why.
7. **Prove locally** — pristine + test patch: `base` rc 0 with nonzero cases; `new` rc ≠ 0 and every authored id red
   for its mapped reason (not a compile error, unless the last-resort manifest rule applies). Run `new` 3× for flakiness.
   `python3 -I scripts/junit_check.py <xml> --expect-ids <ids.txt>`.
8. **Mutation gate** (with the reference from Stage 03) — in `LEDGER.md` § Mutation gate: family A (wrong, must die on a
   named test), family B (correct but different, must pass), family U (accepted gaps). Include a "config-only/no-op" mutant
   and a "headline path only" mutant.
8b. **Family sweep before any upload** — for every requirement, enumerate the axes in
   `reference/quality-checks-playbook.md` §7 (settings incl. options switched after creation, lifecycle moments, routes,
   listings & metadata incl. dates at both ends of a move and implicit ancestors, errors, statistics). One mutant per
   sibling; add steps where the mutant survives and the reference matches the oracle. Then run the TQ mock
   (`skills/olympus-local-review` §TQ).
8c. **One identity, one family** — don't mix unrelated promises in one test (a judge reading a failing run must see
   which sentence it missed). Each new step must be red on the pristine pin for its own reason, not because an earlier
   unrelated feature is refused.
9. **Reward-hacking sweep** — could a solver pass by editing `test.sh`, a fixture, a conftest, a snapshot, the runner
   config, env vars, or by making tests skip? Tests must not read anything the solver writes except through the public API.
   `test.sh` must not trust solver-editable selection files for `new`.

## Test Quality findings

- A finding names one member of a family: list all siblings from the code, write a mutant for each, add tests only for
  those that are licensed by a sentence, in one save.
- If runs already exist: replay candidate tests on the run trees (`scripts/runs_summary.py --replay` notes); add only
  tests every legitimately-correct run passes; a test every run fails is a description wall, not a test.
- "Test rejects correct code" → relax to the licensed level or state the requirement (Stage 01), never both silently.
