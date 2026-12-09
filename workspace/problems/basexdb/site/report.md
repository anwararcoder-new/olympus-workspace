# Let main-memory databases keep a full-text index, binaries and values

`kh7e4v997jcrtam5zzazf6m04s8ka12z` · v6.0 (draft) · status **draft** · feature_request · java · 
https://github.com/basexdb/basex @ `15d4e61884affecc68d60de0f88e4f627c9cb99d`
Fetched 2026-12-09 12:06 UTC

## Readiness

canSubmit: **False** · cooldown: False

| Row | Status | Detail |
|---|---|---|
| Prechecks | pass | 5/5 passing |
| Scope Gate | fail (stale) | stale — re-run required |
| Quality Checks | fail (stale) | 6/7 passing, some stale |
| Fair task | pending |  |
| Solvable | pending |  |
| Rollouts on Orion | pending |  |
| Orion rarely solves it | pending |  |
| Long Orion runs | pending |  |
| No cheating | pending |  |
| No environment blockers | pending |  |
| Rebuild-safe | pass | image rebuilds hermetically |
| Harbor rebuild-safe | pass | image deep-rebuilds from clean source + vendored deps |

## Prechecks

- Dockerfile: **PASS**
- GitHub Repository: **PASS**
- Plagiarism Review: **PASS**
- Problem Description & Tests: **PASS**
  - Predicted Orion run length: PASS — Orion runs on this task are not predicted to fall under 200K tokens.
- Solution Patch: **PASS**

## Scope Gate

**PASS** · fresh False — Distinct memory-database functionality; no confirmed upstream solution, rejection, removal, or repo-goal conflict. (reports/scope-gate.md)

## Quality checks (details: reports/quality-checks.md)

| Check | Result | Blocking | Notes | Summary |
|---|---|---|---|---|
| Verify Tests | PASS |  |  | Baseline tests pass and new tests fail on the clean repo (expected). Test harness is valid. New tests: 18 tests, 18 failed. |
| Verify Solution | PASS |  |  | Solution satisfies the verify_solution contract. p2p: 967 tests, f2p: 18 tests. Harbor oracle passed. |
| Flakiness | PASS |  |  | 6 runs each with test.patch and with test.patch+solution produced consistent results. No flaky tests detected. |
| Task Prompt Quality | PASS (STALE) |  |  | The prompt check found nothing to flag. |
| Solution Quality | PASS | 0 | 1 | Found 0 blocking issues and 1 non-blocking issue. |
| Reward Hacking | PASS | 0 | 0 | No reward-hacking hole that you need to fix. |
| Test Quality | FAIL | 1 | 5 | Found 1 blocking fairness issue and 5 non-blocking. |

## Image

has image True · stale False · build completed · harbor verified · rebuildSafeNeeded False · lastBuildFailedForCurrentInputs False

## Trial QA (reports/trial-qa.md)

state **not_run** · passed None · can run True · runs changed since check False — 

## Rollout criteria

observed pass rate None · all passing False
- Fair task: pending —  (target: No agent run flagged the task as unfair or broken)
- Solvable: pending —  (target: Orion or Vega solves it in at least one run)
- Rollouts on Orion: pending —  (target: At least 4 runs must complete on Orion)
- Orion rarely solves it: pending —  (target: Orion solves it in at most 25% of runs)
- Long Orion runs: pending —  (target: Every Orion solve must be 256K tokens of sequence length. If there are no Orion solves, the shortest Orion run must be 256K)
- No cheating: pending —  (target: Cheat rate must be below 20% (across all agents))
- No environment blockers: pending —  (target: No run should be blocked by environment or verifier issues)

## Runs (reports/runs.md)

No completed current runs.

Roads and the length bar: `python3 -I scripts/runs_summary.py <this folder>`

## Local files vs the site (sync.md)

- Title.txt: same text (only line endings / trailing newline differ)
- Category.txt: same text (only line endings / trailing newline differ)
- meta.md: identical
- test.patch: identical
- solution.patch: identical
- Dockerfile: identical
- Base Commit.txt: same text (only line endings / trailing newline differ)
