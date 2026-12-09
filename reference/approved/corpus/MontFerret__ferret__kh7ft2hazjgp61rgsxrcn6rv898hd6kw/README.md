# Problems accepted after the 17/11/2026 update

Three problems, all on ferret (the debugger), all accepted under the new flow (Trial QA instead of Auto Review).

Each problem folder holds the bundle (meta, solution, test, Dockerfile, Title) and an `agent-runs/` folder with the
whole graded round (passing and failing runs), plus `RUNS.txt` with every run's verdict. Each run has solution-patch,
workspace-diff, trajectory, junit-new, junit-baseline and test-log.

| # | Title | Feature | Accepted | Who passed | Sequence length |
|---|---|---|---|---|---|
| 1 | Replace a function while the debugger is paused | `ReplaceFunction(ctx, name, source)` | 18/11/2026 (r15) | Orion #2 only | 383K |
| 2 | Mock a function while the debugger is paused | `MockFunction(ctx, frame, name, expression)` | 21/11/2026 (r36) | Orion #8 + Vega #11 | 353K |
| 3 | Call functions while the debugger is paused | `Invoke(ctx, frame, expression)` | 22/11/2026 (re-eval 2) | Orion #7 only | 448K |

---

## 1. Replace a function while the debugger is paused

- **Feature:** replace a FUNC with new code while the debugger is paused. The new code is compiled as if it were
  written in place of the old definition. Calls that start afterwards use it; calls already running finish on the old one.
- **Folder:** `E:\Olympus\YYousseff\request\Replace a function while the debugger is paused\save\`
- **Final bundle:** meta `2516e0e8`, solution `4b19e7e3`, test `bf6955b5`, Dockerfile `5fc07e9a`, Title `612beb23`
- **Result:** challenge `kh72q4t1...` (agent-runs (2)): Orion #2 passed alone (383K), Nova 0/4, Vega 0/4.
- **What made it pass:** we removed `var/seen-by-a-running-frame` and replaced it with VAR scenarios next to a loop
  with SORT. The diff-fuzz separated Orion #2 from Nova #8 with them.
- **Note:** it had been accepted before, on 8/11. After the update it went from r4 to r15 (SQ twice, Plagiarism, and
  several TQ rounds) until it was accepted again.
- **Round:** 12 runs (Nova #5-8, Orion #1-4, Vega #9-12). The passing run is
  `Orion-2-PASS_VERIFIED_rd776s48y7tw36vcqnradfa4as8jfg56` (junit-new: 9/9 pass).

## 2. Mock a function while the debugger is paused

- **Feature:** every call to the FUNC skips the body and returns an expression, evaluated as if it were a `RETURN` at
  the start of the body. Sending an empty string removes the mock.
- **Folder:** `E:\Olympus\YYousseff\request\ferret-mock\save\`
- **Final bundle:** meta v4 `b201e009`, solution `0d138bc9`, test `286473a0`, Dockerfile `d9bd7cec`, base `3dcc1849`
- **Result:** challenge `kh7ft2hazjgp61rgsxrcn6rv898hd6kw`: Orion 1/4 (#8, 353K), Vega 1/4 (#11), the rest
  FAIL_VERIFIED with no flags.
- **What made it pass:** we brought it back under the 21/11 rules (Nova no longer had a requirement). A test that
  rejects `&&` and `||` (because EvaluateFrame rejects them) separated Orion #8 from the others. Trial QA asked for a
  test of a FUNC with an empty body, and that one failed Vega #9.
- **Round:** 8 runs (4 Orion and 4 Vega). The folders are numbered 1-4 as in the original zip:
  `Orion-1-PASS_VERIFIED` = Orion #8 on the platform, and `Vega-1-PASS_VERIFIED` = Vega #11 (details in RUNS.txt).

## 3. Call functions while the debugger is paused

- **Feature:** like EvaluateFrame, but it can call query FUNCs and host functions while the debugger is paused, as if
  the query called them at the place where the frame is stopped.
- **Folder:** `E:\Olympus\YYousseff\request\Call functions while the debugger is paused\save\`
- **Final bundle:** meta `aa521008`, solution `64e77887`, test `9afec66f`, Dockerfile `d9bd7cec`, base `3dcc1849`
- **Result:** challenge `kh75kh0d5qas5n9gk1nmtgv35n8hadg9`: Orion #7 PASS_VERIFIED (448K), the other 7 FAIL_VERIFIED.
- **What made it pass:** we restored the batch from 18/11 (batch-dfcd14f1) by pushing the exact old meta. The page
  showed "Re-eval 8" for 38 tokens. After that Trial QA passed with 0 blocking.
- **Round:** 8 runs (Orion #5-8 and Vega #9-12). The passing run is
  `Orion-7-PASS_VERIFIED_rd7ayy60wbcc5rcyc5z1pkymjh8jp814`.
