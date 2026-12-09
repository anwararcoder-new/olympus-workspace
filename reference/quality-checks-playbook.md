# Quality checks playbook — pass every one, first time

Sources: the 16 accepted problems (final reports in `reference/approved/corpus/*/checks*.json`), the 17-version
hibernate history, and the basex-mainmem-parity rounds (Dec 2026: 1 SQ blocking round, 5 TQ blocking rounds).
For each check: what it really does, what failed before, how to pre-empt it locally (`skills/olympus-local-review`),
and how to repair it in one round.

Golden rules for all seven:
1. **A finding names one member of a family.** Fix the family: enumerate every sibling (settings, routes, lifecycle
   moments, both ends of a move, every ancestor level, every listing attribute), write one mutant per sibling, add
   a test step only where the mutant survives and the reference matches the oracle. One member at a time cost
   basex 5 TQ rounds (~60 tokens).
2. **Run the local mock of the check before paying for the real one.** Same rubric, fresh subagent, no access to the
   artefact the real check doesn't see.
3. **Non-blocking notes never block submission.** After a check passes, do not change the artefact it judged just to
   clear a non-blocking note: every rerun is a fresh chance to get a new blocking finding. Exception: a note that
   exposes a real correctness, determinism or fairness risk.
4. **Know what a save stales** (`reference/platform.md` §2). Prefer tests-only saves once SQ has passed.

---

## 1. Verify Tests (`verifyTests`, 0.5)

Checks: test patch on the clean repo; `base` passes, `new` fails.
Fails when: new tests compile into or run in `base`; a new test already passes at base (preservation-only case);
`new` selects zero tests; JUnit missing/stale; `test.sh` not executable; a test is red only because of a
compile error that hides which behaviour is missing (allowed only as last resort, see Stage 02 §6).
Pre-empt: `local_gate.sh` cells test-base / test-new; `junit_check.py --expect all-fail`; for every new test, the first
differing step on the pristine pin must be the feature reason (basex: `propertiesAfterUpdates` first failed because
CREATE DB with FTINDEX was refused; switched to value indexes so it failed on the stale property).

## 2. Verify Solution (`verifySolution`, 0.5)

Checks: base + new pass with the solution; offline + uid 1000 (`offlineUidPassed`); Harbor oracle; the solution must not
change tests that `base` runs (`base_tests_in_solution_files`).
Pre-empt: `local_gate.sh` combined cells (`--network none --user 1000:1000`), `leak_scan.py` (flags edits to existing
tests). Keep generated or mechanically-forced test edits out of `base`.

## 3. Verify Flakiness (`verifyFlakiness`, 0.5)

Checks: 6× without and 6× with the solution; any result change fails.
Risky patterns seen: wall-clock windows (basex `resourceListings` sleeps 1.1 s and checks a ±1000 ms window — passed,
but TQ flagged it three times), shared `/tmp` (give the JVM/process a private temp dir in `test.sh`), random ports,
iteration order of maps, parallel test execution, goroutine watchdogs that keep running after timeout (ferret note).
Pre-empt: run every changed test 5× locally; prefer comparisons that don't depend on the clock (but don't weaken a
check that must reject a wrong time base — compare with a date read before the action, not with a loose window).

## 4. Task Prompt Quality / Description Quality (`descriptionQuality`, 4)

Rubric (Dec 2026 update + earlier):
- **One singular purpose.** No bundling of unrelated changes to make the task harder or longer. Every requirement must
  serve the one stated outcome (the "purpose test": delete the requirement — does the stated purpose still hold? If
  yes, it was bundled).
- **No sequence-length hacking.** Nothing added to force reading or work that the purpose doesn't need.
- **Clear instructions.** No "you can", "you may", "feel free", "optionally", "ideally", "consider". Say what must happen.
- **End behaviour only.** State observable behaviour and only the necessary interface facts (function/command names
  and signatures for feature requests). No implementation steps, files, helpers, algorithms.
- AI-written style, templated structure, redundancy, inferable info, prescriptive wording; **requirementCount**
  (failed at 16 sentences; accepted texts are 7–16 sentences, ≤ 10 requirements by kit rule).
Pre-empt: `desc_lint.py` (now also flags unclear wording) + local DQ mock (skill `olympus-local-review` §DQ) + blind read.
Repair: rewrite the flagged sentence from the ledger; never trim words to dodge the count — delete a whole sentence.
Description edits stale every run; get this right before the first batch.

## 5. Solution Quality (`solutionQuality`, 12)

Checks: runs the reference on realistic inputs for every behaviour the prompt + repo + standards require, crossing each
named behaviour with each named mode; never sees hidden tests. Blocking = a wrong output with input, expected, received.
What blocked before:
- **Base bugs on the promise's path** (basex: stale `meta.size` after updates on main memory — pre-existing, but the
  broad "identical results" sentence covered it; U7 NPE in `index:element-names`). A broad sentence makes every
  pre-existing divergence on that path yours.
- **Half of a parallel bookkeeping**: the disk path updates N fields at M moments; the new path updates a subset.
  Diff every field the twin touches, at every moment it touches it.
- Behaviour × mode gaps (hibernate: every versioning type, every storage mode).
Pre-empt: local SQ mock (`olympus-local-review` §SQ): a fresh agent writes probes from the description only and runs
them on the reference against the oracle (disk twin, existing door). For stateful stores add ~24 seeded random histories.
Repair: fix the governing cause + its siblings; add a test the old reference fails (back to Stage 02).
Non-blocking notes (refactor suggestions, duplicated helpers): leave them once SQ passed — basex reverted a MemFiles
refactor because it forced an SQ rerun for nothing.

## 6. Reward Hacking (`rewardHacking`, 2)

Checks: solver-position agents try to pass without implementing: edit tests/test.sh/fixtures/runner config, skip tests,
fake results, read hidden expectations.
Pre-empt (local RH mock, `olympus-local-review` §RH):
- `test.sh` decides selection from the frozen authored list, not from solver-editable files; every declared new test
  missing from the report is written as a failure.
- Tests read only through the public API; no oracle files the solver can overwrite in place; expected values produced
  by the repo while the test runs.
- A per-test completion marker written by the test itself and checked by `test.sh` defeats "exit early / System.exit /
  skip" tricks (basex `completed()` — TQ calls it clutter as a non-blocking note; keep it if it is your RH defence).
- The image's `.git` must not contain refs beyond the pin (future upstream commits = a cheat path).

## 7. Test Quality (`verifyFairness`, 12) — the expensive loop

Checks: runs hidden tests without your solution; names (a) a requirement no test checks — "a realistic wrong solution
passes every test", and (b) tests that reject correct code. Starts only after SQ passes.
What it found on basex, round by round (all were **fair**; each was one member of a family):
1. OPTIMIZE ALL: statistics/facets after rebuild not checked. 2. a session setting switched mid-life (MAINMEM off)
→ builder chosen by option, spill files. 3. AUTOFLUSH off → properties until FLUSH. (Sweep found MAXCATS, MAXLEN,
FLUSH/db:flush survivors too.) 4. directory date after delete. 5. directory date: rename target, moved directory keeps
its date, missing ancestors created by a nested store.
Families to sweep **before the first TQ** (for any "same results as X" promise):
| Axis | Enumerate |
|---|---|
| Settings | every option that changes the observable state: flush/commit, index maintenance, limits (max lengths, categories), include lists, caches, memory/spill switches, options switched *after* creation |
| Lifecycle moments | after create, add, update, delete, rename/move, flush, optimize/rebuild, failure, reopen (if in scope) |
| Routes | command vs function vs API vs REST/MCP; every door that reaches the same state |
| Listings & metadata | every attribute a listing reports: sizes, dates, types, counts, order; for dates: both ends of a move, the moved item, every ancestor created implicitly, replace-in-place (no change) |
| Errors | type/code + message if the text promises messages; state unchanged after the error |
| Statistics | counts, facets, name/path summaries, after every lifecycle moment |
Pre-empt: local TQ mock (`olympus-local-review` §TQ) + mutation gate with one mutant per family row.
Repair rule: probe reference vs oracle for every sibling; add steps only where the mutant survives and the reference is
right; keep tests in the existing identity that owns that requirement (or a dedicated identity when it would otherwise
blur the failure family — basex split `propertiesAfterUpdates` out of `fullTextIndexLifecycle`).
**If TQ keeps finding new corners of one sentence after two family sweeps, the sentence is too broad.** Narrowing it is a
description edit (stales everything); decide before runs exist.
Recurring non-blocking notes (shared /tmp watch, wall-clock windows, wrapper markers, runner-specific filters): keep
`test.sh` isolation (private tmpdir) and leave them unless they cause a real failure in the platform harness.
