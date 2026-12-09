# Local check: basexdb

2026-12-09 14:43 · mode standard · upload fingerprint `2204ae5f40274a21` · **NOT READY (3 failing)**

| Gate | Status | Detail |
|---|---|---|
| S1 files | PASS | all upload files present |
| S2 description lint | WARN | WARN file should end with exactly one newline |
| S4 patches + leak scan | PASS | patches apply, compose both ways, trees match, no leaks |
| S5 Dockerfile guidelines | FAIL | a RUN line executes tests (compile-only is fine)<br>no `chmod -R a+rwX /app ...` (uid 1000 must write /app and tool caches) |
| S6 test.sh contract | PASS |  |
| D1 build image | PASS | reused image olympus-check-basexdb (Dockerfile and pin unchanged) |
| D2 Verify Tests (base green, new all red without solution) | PASS | base cases=968 failed=0 skipped=1 passed=967 / new cases=18 failed=18 skipped=0 passed=0 |
| D3 Verify Solution (base + new green with solution, offline, uid 1000) | PASS | base cases=968 failed=0 skipped=1 passed=967 / new cases=18 failed=0 skipped=0 passed=18 |
| D4 Flakiness (3 runs per cell, site does 6) | PASS | identical per-test results in every run |
| D5 image hygiene (pin only, no future refs, uid 1000 writable) | FAIL | not writable by uid 1000: /app/.git/objects/pack/pack-3094f44467889f3c02b7c559f97acf50a61b2d8d.pack /app/.git/objects/pack/pack-3094f44467889f3c02b7c559f97acf50a61b2d8d.idx /app/.git/objects/pack/pack-3094f44467889f3c02b7c559f97acf50a61b2d8d.rev |
| D6 runtime | PASS | slowest cell 40s |
| D7 rebuild-safe (no-cache rebuild) | SKIP | runs with --full |
| S3 ledger (<=10 requirements, rule matrix) (18 authored ids from this run) | PASS | requirements=9 matrix_rows=18 authored_ids=18 |
| M  local AI mocks (DQ, SQ, RH, TQ on the current bytes) | FAIL | DQ: MISSING; SQ: MISSING; RH: MISSING; TQ: MISSING<br>run the olympus-local-review skill for these, then `local_check.py record` |

## Mocks

| Mock | Status | Date | Note | Judges |
|---|---|---|---|---|
| DQ | MISSING |  |  | Title.txt, Category.txt, meta.md |
| SQ | MISSING |  |  | meta.md, solution.patch |
| RH | MISSING |  |  | meta.md, test.patch, Dockerfile |
| TQ | MISSING |  |  | meta.md, test.patch, solution.patch |
| FAIR (optional) | MISSING |  |  | meta.md, test.patch, Dockerfile |
| TRIALQA (optional) | MISSING |  |  | meta.md, test.patch, solution.patch |

## If you upload now
Changed since the upload of 2026-12-09 14:06: test.patch.
- test.patch: stales Prechecks, Verify Tests, Verify Solution, Flakiness, RH, TQ; runs can be re-graded with Re-evaluation; SQ stays

Not measurable locally: Scope Gate, the real Orion/Vega sequence length, Long Orion runs and the
Orion solve rate. Use the Stage-00 forecast, the FAIR solve probe and the purchase order in PLAYBOOK step 9-10.
