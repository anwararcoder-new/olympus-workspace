---
name: olympus-run-reader
description: Analyse Olympus agent runs (Orion/Vega) - sequence lengths, compaction, solves, the length-bar roads (design for 300K), failing-test families, fairness of each failure, and false-pass risk of each pass. Use after any Quick check or batch, before Trial QA, and when deciding how to harden or clarify a task.
---

# Reading agent runs

Inputs: run `python3 scripts/fetch-info.py --problem-dir <problem>` first (read-only; works on the Starter tier). It
writes `site/runs-list.json`, `site/runs-index.tsv`, `site/reports/runs.md` and, for every current run not downloaded
yet, `site/agent-runs/<run id>/` with `trajectory.json` (seq and compaction), `eval-result.json` or
`workspace-diff.patch`, `junit-new.xml`, `junit-baseline.xml`, `solution-patch.patch`, `test-log.txt`, `run.json`,
`run.txt`. Stale runs are skipped unless `--runs all`. A hand download into `site/agent-runs/<run>/` (with `run.txt`)
also works.

1. `python3 -I scripts/runs_summary.py <problem>/site` — table per run + road check:
   - Road S: 4 Orion runs, exactly 1 solve, that solve ≥ the bar (default 300K; pass --bar for the live value). No Vega needed.
   - Road W: 4 Orion runs, 0 solves, shortest Orion ≥ the bar, then ≥ 1 Vega solve (buy Vega one at a time).
   - Flags: Orion solve under the bar = blocker for this version; > 25 % Orion solves = too easy; 0 solves after 4 Orion
     and 4 Vega = too hard/unfair.
2. **Families** — group failing tests by the requirement R# in `LEDGER.md`. Good shape: each failing run misses 1–3
   tests on sentences the text states plainly (fair). Bad shapes:
   - every run fails the same test → wall → state it in the text (Stage 01) or remove the test;
   - fails on something no sentence states (`FAIL_UNDOCUMENTED_REQUIREMENT`) → relax test or add the sentence;
   - environment / harness errors → Stage 02/05 owner.
3. **Passes** — for each pass, diff its `solution-patch.patch` against the reference file by file; probe it against
   every sentence (disposable script). A violation of a stated sentence = missing test (Trial QA would call it
   FAIL_FALSE_PASS): add the smallest fair test (tests-only save → re-evaluation).
4. **Too many / too short Orion solves** — per-agent code comparison to find the central promise the short run skipped;
   only a licensed, fair test or a natural (not padded) scope item may be added. Replay candidate tests on all run trees
   first; keep only tests that every legitimately-correct run passes.
5. **Length** — read `trajectory.json` to see where compaction happened and how much was read before it. Runs that never
   compact ≤ ~247K: if Orion solves without compacting, the task is too local; go back to Stage 00 §length.

Write the conclusion into `LEDGER.md` § Runs with the predictions you made before the batch and how they scored.
