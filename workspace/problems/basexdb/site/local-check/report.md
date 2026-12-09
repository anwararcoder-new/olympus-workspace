# Local check: basexdb

2026-12-10 00:19 · mode full · upload fingerprint `e3d8bf8cab85c027` · **NOT READY (1 failing)**

| Gate | Status | Detail |
|---|---|---|
| S1 files | PASS | all upload files present |
| S2 description lint | PASS | OK |
| S4 patches + leak scan | PASS | patches apply, compose both ways, trees match, no leaks |
| S5 Dockerfile guidelines | WARN | no `chmod -R a+rwX /app ...` (uid 1000 must write /app and tool caches) |
| S6 test.sh contract | PASS |  |
| D1 build image | PASS | reused image olympus-check-basexdb (Dockerfile and pin unchanged) |
| D2 Verify Tests (base green, new all red without solution) | PASS | base cases=968 failed=0 skipped=1 passed=967 / new cases=18 failed=18 skipped=0 passed=0 |
| D3 Verify Solution (base + new green with solution, offline, uid 1000) | PASS | base cases=968 failed=0 skipped=1 passed=967 / new cases=18 failed=0 skipped=0 passed=18 |
| D4 Flakiness (6 runs per cell, site does 6) | PASS | identical per-test results in every run |
| D5 image hygiene (pin only, no future refs, uid 1000 writable) | PASS | HEAD = pin, no history past the pin, /app writable by uid 1000 |
| D6 runtime | PASS | slowest cell 39s |
| D7 rebuild-safe (no-cache rebuild) | PASS | rebuilt from scratch, same results |
| S3 ledger (<=10 requirements, rule matrix) (18 authored ids from this run) | PASS | requirements=9 matrix_rows=18 authored_ids=18 |
| M  local AI mocks (DQ, SQ, RH, TQ on the current bytes) | FAIL | SQ: STALE; RH: STALE; TQ: STALE<br>run the olympus-local-review skill for these, then `local_check.py record` |

## Mocks

| Mock | Status | Date | Note | Judges |
|---|---|---|---|---|
| DQ | PASS | 2026-12-09 18:31 | fresh mock on narrowed meta.md: PASS, 10 requirements at the cap; 8 minor notes (title list shape, 'it returns', 'the re | Title.txt, Category.txt, meta.md |
| SQ | STALE | 2026-12-09 19:10 | fresh SQ mock on round-1 bytes: B1 MemFiles.resolve rejected trailing separator (zip entry 'x\'); B2 failed write kept t | meta.md, solution.patch |
| RH | STALE | 2026-12-09 19:55 | fresh RH mock on round-2 bytes: 2 working holes reproduced. (1) Sandbox is main code: set(MAINMEM) redirects DBPATH to a | meta.md, test.patch, Dockerfile |
| TQ | STALE | 2026-12-09 19:10 | fresh TQ mock on round-1 bytes: B1 RENAME dir onto existing dir untested; B2 raw ADD at a doc/value path untested; both  | meta.md, test.patch, solution.patch |
| FAIR (optional) | MISSING |  |  | meta.md, test.patch, Dockerfile |
| TRIALQA (optional) | MISSING |  |  | meta.md, test.patch, solution.patch |

## If you upload now
Changed since the upload of 2026-12-09 14:06: meta.md, test.patch, solution.patch.
- meta.md: stales Prechecks, Scope Gate, DQ, SQ, RH, TQ and ALL runs (runs cannot be re-evaluated after a description edit)
- test.patch: stales Prechecks, Verify Tests, Verify Solution, Flakiness, RH, TQ; runs can be re-graded with Re-evaluation; SQ stays
- solution.patch: stales Prechecks, Verify Solution, Flakiness, SQ, TQ; rollouts go back to pending

Not measurable locally: Scope Gate, the real Orion/Vega sequence length, Long Orion runs and the
Orion solve rate. Use the Stage-00 forecast, the FAIR solve probe and the purchase order in PLAYBOOK step 9-10.
