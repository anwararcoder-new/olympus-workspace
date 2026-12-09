# versioning_conversion: lessons for the next sub

Accepted on 2026-11-21 (draft kh76agjnp7390s65znpckhk4298hkvhn, v1 locked). Final readiness: Prechecks 5/5,
Scope Gate, Quality Checks 7/7, Fair task, Orion 1/4 solved (the only solve at 302K sequence length),
Vega 0/4, no cheating, no environment blockers, Trial QA "every reviewed run was graded correctly".
The section numbers below point into `iterate/ISSUES.md`.

## 1. The difficulty target, stated exactly

- Orion solves at most 1 of 4 runs (25%), and at least one Orion or Vega run solves.
- **Every** solving Orion run must reach 256K tokens of sequence length. The readiness line is "shortest
  solving run", so the bar is the minimum, not the average. If nothing solves, the shortest Orion run
  must clear 256K.
- At least 4 completed runs each on Orion and Vega. Trial QA must run (and pass) before Submit.

How this task moved:

| batch | result | sequence lengths |
|---|---|---|
| local gate 1 (4 local solvers) | 3/4 solved | 429K-450K |
| local gate 2 (hardened) | 1/4 solved | 408K-585K |
| platform 2026-11-10 | Vega fail (unfair, 739K), Orion fail (483K) | |
| platform 2026-11-20, Orion x4 | 3/4 solved, 1 regression | solves 232K, 219K, 302K; fail 348K |
| after the truncated-index test (v1) | Orion 1/4, Vega 0/4 | the solve is 302K |

Lessons:
- **Local solver lengths overstate platform Orion by about 1.5-2x** (430-585K locally against 219-348K on
  the platform). The precheck "Predicted Orion run length" said about 208K, which was close to the real
  short solves. Treat that precheck as the honest early signal and design for a prediction of 300K or more.
- A local 1/4 can be wrong in both directions: part of gate 2's "fair" failures rested on an unfair seam
  (section 22), so the platform batch had more solves than the gate predicted.
- When too many runs solve, the lever that worked was a **per-agent code comparison** (reference against
  each run, file by file), not blind edge probing. 48 desc-grounded probes found nothing (section 28); one
  code-only diff pass found the real divergence (catalogue files of truncated revisions, section 29).
  Each candidate test then went to a blind subagent that saw only the desc and a clean base repo.
- Adding a fair test after rollouts re-grades the existing runs: the v1 Orion runs finished in about
  7 minutes and the solve kept its 302K length, so the same trajectories were evaluated against the new
  tests (inferred from timing and the unchanged length).
- Short solves are the risk. A task where Orion's solving runs sit at 220-300K needs a hidden seam that the
  short runs skip and the long ones find; plan one or two of those in reserve before the first batch.

## 2. Solution Quality: what the reviewer flagged, and the habit that prevents it

1. **Every structure the promise covers must follow it** (section 7). "Stored the way they would have been"
   was read literally: the rewrite re-versioned record pages but wrote HOT index leaves as full dumps, and
   that was a High. Before writing the solution, list every persistent structure (record pages, index
   leaves, side pages, overflow pages) and make each one go through the target's own write policy.
2. **Internal scratch state is the most re-flagged area** (sections 8, 9, 24, 25). Four rounds went to the
   scratch resource: deleting a real user resource with the same name, a fakeable marker, a reserved
   suffix that hid pre-existing resources, reserved names in `createResource`. The design that passed: the
   first free `<name>$versioning-rewrite[-N]`, owned only when it carries a marker file, leftovers removed
   only when marked, no user name reserved, and a refusal (never a delete) when an unowned directory is in
   the way. Start from that shape.
3. **Crash safety of any swap** (section 10). Make one atomic step the commit point (here the config moved
   with ATOMIC_MOVE), keep the original aside, and recover from disk state when the resource is next opened
   and at the start of the next call.
4. **A reviewer false positive still needs an answer in the code** (section 10, author re-stamped). Probe
   it, and if it is safe, leave a one-line comment at that spot saying why, so the next round does not
   re-flag it.
5. **Base bugs on a reused path become your blocking issue** (section 25). Window 1 lost history because
   of a base INCREMENTAL/SLIDING chain bug. Probe every boundary value the desc accepts (here
   `revisionsToRestore = 1`) on native resources at BASE before uploading. Fix the base bug in the
   solution and add a test row for it.
6. **Documented repo invariants beat local preference** (section 27). Resource IDs are "NOT reused"
   (`HOTLookupCache.java:416`), so the scratch resource must reserve its ID like `createResource`. Grep for
   such invariants before choosing.
7. **Convention notes that cost a round each:**
   - `spotlessApply` on patch-added lines only;
   - reuse the shared helper (`invalidateResourceCaches`) instead of a copy;
   - delete helpers that a later fix made obsolete;
   - in hot paths, visitor fields instead of per-page lambdas;
   - javadoc states the contract, not the history.
8. **The two notes still open at acceptance**, cheap to do from the start next time:
   - add a CHANGELOG entry under `## [Unreleased]` / `### Added` for any new public API;
   - don't repeat a long builder chain (`copyWithVersioning` against `deserialize`); share one
     `toBuilder()`-style helper.

## 3. Test Quality (verifyFairness): what was unfair or under-covered

1. **Assert only what the desc promises for that exact case** (section 12). "Changes nothing" was promised
   for the open-session refusal only. Asserting it for `revisionsToRestore < 1` was ruled unfair.
2. **A desc clause with no observable outcome is an untested requirement forever** (sections 17, 18, 21).
   Either give it an outcome ("throws an exception and changes nothing") or delete it. A clause that
   cannot be isolated through the public API (temporal aggregates always need a projection index) has to
   be deleted.
3. **A category in the desc needs a non-default member and every place it can occur:**
   - "any indexes besides path, CAS and name" needed a VALIDTIME case, not only projection (section 27);
   - an index in an earlier revision, not only the latest (section 24);
   - an index only a truncated revision had (section 29).
4. **Don't clear caches between the call and the assertions** (section 27). Tests that called
   `clearGlobalCaches()` after the change hid a missing cache invalidation. Read in the same process, and
   on the same handle, right after the call.
5. **Physical size checks are a trap:**
   - count only real data: the allocator's zero-filled preallocation tail made "trim vs keep" decide the
     result, which was unfair (section 22);
   - exclude files that change on a mere open, like the database `.lock` with its random token
     (section 26);
   - before any byte-exact equality, check which files change across one open/close.
6. **Run a "config-only" mutant** (section 22): change the settings and do nothing else. It passed most
   logical rows. The weakest assertion that killed it was "the longest fragment chain equals a native
   twin's". Exact layout equality failed a legitimate agent, so it was too strict.
7. **Compare identity, not labels** (section 22): `admin` is re-minted with a fresh UUID per open, so
   compare the user id and not only the name.
8. **Hygiene notes:**
   - javadocs describe behaviour, not wrong implementations;
   - no "Hidden tests" wording;
   - spotless on the test files;
   - keep separator comments short enough that the formatter doesn't wrap them (the one note open at
     acceptance).
9. **The requirement list is non-deterministic.** "Partial" items shift between runs (sections 15-17).
   Stop iterating after repeated PASS with 0 unfair, and don't chase open-ended sampling suggestions.

## 4. Harness and flake lessons

- `:sirix-core:test` `dependsOn` three isolated suites. When the allocation-budget one fails on a busy
  runner, every hidden test reports as failed. test.sh skips them with `-x` (section 16).
- The base `RevisionIndex` rejects a wall clock that steps backwards ("New timestamp must be >= last
  timestamp"), so any committing test can flake on a loaded host. Rerun before calling it a regression.
- Regenerating test.patch on Windows drops test.sh's `100755` mode. Fix the header every time.
- Spotless in the container needs `git update-ref refs/remotes/origin/main HEAD` and network access for
  the Eclipse formatter.
- Run at most two 8 GB grading containers at once. Four hung Docker Desktop.

## 5. Platform and CLI flow (shipd v0.4.0)

- `npm install -g @shipd-ai/cli`, then `shipd login` (browser; the user does it). The token lasts 7 days.
- Push one field: `shipd problems push <ID> --test-patch-file <file>`. Then
  `shipd problems pull <ID> -d <dir>` and `cmp` against the local file before running anything.
- Check keys: Verify Solution = `verifySolution`, Solution Quality = `solutionQuality`, Test Quality =
  `verifyFairness`. Run one with `shipd checks run-check <ID> --check=<key>` and
  `shipd checks wait <ID>`. Read the verdict with `shipd checks view <ID> --json` under
  `dynamicChecks.<key>.output.authorReport`, and check `stale` is false.
- The user's order: Verify Solution, then Solution Quality, then Test Quality, then stop.
- A test.patch push makes Prechecks and the Scope Gate stale; they need a rerun before Submit.
