# Submission criteria playbook — every readiness row

Live panel values win over this file. As of 2026-12-09: Vega runs are **no longer required**; you need ≥ 1 solve from
Orion **or** Vega; Orion ≥ 4 runs; Orion solves ≤ 25 %; long-horizon design target **300K** (check the live
"Long Orion runs" threshold: it was 256K; design for ≥ 300K either way).

| Row | Passes when | Decided at | How accepted tasks passed it | Kit gate |
|---|---|---|---|---|
| Prechecks | 15/15 | Stages 00–05 | eligible repo, hex test names, ASCII prose, valid diffs, Dockerfile guidelines | `repo_gate`, `desc_lint`, `leak_scan`, `verify_patches` |
| Quality Checks | 7/7 current PASS | Stages 01–03 | see `quality-checks-playbook.md` | `olympus-local-review` (mock DQ/SQ/TQ/RH) |
| Fair task | no run flags unfair/broken | Stages 01–02 | every failing test traces to a plain sentence; oracle from the repo | rule matrix + blind read + Trial QA pre-read |
| Solvable | ≥ 1 solve (Orion or Vega) | Stage 00 difficulty + Stage 01 clarity | 5–8 fair families, no wall | runs_summary family table |
| Rollouts on Orion | ≥ 4 completed Orion runs | purchase plan | — | PLAYBOOK step 9–10 |
| Orion rarely solves | Orion solves ≤ 25 % | Stage 00 depth | ≥ 3 layers reworked; families spread | stop-loss + dilution rule |
| Long Orion runs | every Orion solve ≥ bar; none → shortest Orion run ≥ bar | **Stage 00 idea** | compacted solves 302K–455K | length forecast ≥ 300K |
| No cheating | cheat rate < 20 % | Stage 02 harness, Stage 05 image | RH-proof `test.sh`, no future refs | local RH mock |
| No environment blockers | no run blocked by env/verifier | Stage 05 | offline deps, memory-sized jobs, non-root writable | `local_gate.sh` 4 cells |
| Rebuild-safe | hermetic rebuild | Stage 05 | pinned versions, checksummed downloads | Dockerfile checklist |
| Harbor rebuild-safe | deep rebuild from clean source + vendored deps | Stage 05 | no mutable remote state, no network after build | Dockerfile checklist |
| Trial QA (no false positives) | every graded rollout graded right | Stages 01–02 | passes probed vs every sentence before Trial QA | step 11 pre-read |

---

## Fair task
Unfair = a run fails on something the text never states (`FAIL_UNDOCUMENTED_REQUIREMENT`) or the environment breaks.
- Each test identity owns one requirement family; mixed identities blur the judge's reading (basex split properties out
  of the full-text test).
- Over-pinning is unfair: exact prose only when the text promises it ("errors, with their messages"); order only when
  the text promises order (basex compares names as sorted sets).
- A base quirk a test relies on must be a sentence; a disk/twin behaviour that a careful solver can observe by running
  the twin is fair under a "same as X" sentence.
- Before the batch: blind read. After the batch: every failing test → R# → quoted sentence (`LEDGER § Runs`).

## Solvable + Orion rarely solves (the difficulty window)
Target: Orion solves about 1 in 4, long. Levers decided at Stage 00/01, never by traps:
- 5–8 families, each independently missable, each plainly stated → solves spread, no wall.
- A wall (every run fails the same test) = state it more plainly or drop the test.
- Too easy (≥ 2/4 Orion): per-agent code comparison → add a fair test on a central promise the solving runs skipped
  (tests-only save → Re-evaluation re-grades existing runs), or buy more Orion runs only if the rate is near 25 % and
  every solve is long (rate is over all Orion runs).
- 0 solves after 4 Orion (all long): buy Vega runs one at a time until one passes (stop-loss: 4 Vega).

## Long Orion runs (design for 300K)
See `long-horizon-300k.md`. Sequence length can only reach the bar if Orion compacts and keeps working ~55K+ tokens in
its next window. Decided by the idea (layers that must be reworked + modes) and protected by WHAT-not-HOW prose. Never
by bundling or padding (Description Quality now fails both).

## No cheating
- `test.sh`: frozen authored list; missing declared test = failure; no solver-editable selection; per-test completion
  marker if exit tricks are possible.
- Image: `.git` holds no refs/objects past the pin (`git for-each-ref` in the image: only the pinned HEAD); no hidden
  tests, solution, or approved-corpus files anywhere in the image.
- Hidden tests never readable from the repo before grading (they are applied after the run).

## No environment blockers
- All deps fetched at build; offline at run (`--network none`); uid 1000 can write `/app` and every cache.
- Memory: size parallelism from available memory (C++/Rust/Gradle builds killed Vega runs at `-j$(nproc)`).
- Time: `base` and `new` well inside ~10 min each; no test that hangs on a missing feature (bound it).
- Tests isolate temp dirs (private `java.io.tmpdir` / `TMPDIR` in `test.sh`).

## Rebuild-safe / Harbor rebuild-safe
Pinned base image tag + pinned tool versions + checksummed downloads; dependency resolution from lockfiles; no `latest`
fetches beyond the official base image; build works from a clean checkout of the pin with neither patch applied.

## Trial QA
Opens when the run bar is met. Before pressing: probe every passing run against every sentence; diff its patch with the
reference file by file; any violated sentence → add the smallest fair test (tests-only save, Re-evaluation), never
press Trial QA with a known false pass.
