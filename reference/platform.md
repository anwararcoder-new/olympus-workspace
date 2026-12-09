# The platform: checks, prices, staleness, reading the site

Measured by authors of accepted tasks (Nov 2026). Re-check prices on the live page before paying.

## 1. Flow and prices

| Step | Check (key) | Energy | What it really looks at |
|---|---|---|---|
| 0 | Prechecks (5 groups) | 0.5 | repo compliance; description word cap, AI-look (wrapping, em-dashes), category fit, UTF-8/ASCII, plagiarism, URLs, test file name predictability, **Predicted Orion run length**; test patch sanity (git diff, test.sh base/new, exec bit, no solution code, no installs, no malice); Dockerfile guidelines; Python editable/invocation; solution patch syntax |
| 0 | Scope Gate | ~4 | upstream PRs/issues/discussions (open, merged, closed), maintainer rejections, removed-on-purpose, repo fit, overlap with other submissions (compares solutions, not wording) |
| 0 | Build Image | 0.5 | Dockerfile builds; text checks need a current image |
| 1 | Verify Tests (`verifyTests`) | 0.5 | base passes, new fails on clean repo |
| 1 | Verify Solution (`verifySolution`) | 0.5 | base + new pass with solution; offline/non-root sub-gates (`offlineUidPassed`); fails `base_tests_in_solution_files` if the solution edits existing tests |
| 1 | Flakiness (`verifyFlakiness`) | 0.5 | 6× without and 6× with solution, identical results |
| 1 | Task Prompt Quality (`descriptionQuality`) | 4 | AI-written flag, templated structure, redundancy, inferable info, prescriptive wording, **requirementCount** (noisy near its line) |
| 2 | Solution Quality (`solutionQuality`) | 12 | runs the reference on realistic inputs for every behaviour the prompt + repo + standards require, crossing each named behaviour with each named mode; never sees hidden tests |
| 2 | Reward Hacking (`rewardHacking`) | 2 | solver-position agents try to game test.sh / tests / env |
| 3 | Test Quality (`verifyFairness`) | 12 | runs hidden tests without the solution: names requirements with no test, tests that reject correct code, realistic wrong solutions that pass |
| — | Orion run | ~16 | ~40 min median, up to 180 |
| — | Vega run | ~10 | |
| — | Trial QA | 30 (≤12 rollouts) +5 each extra | wrong passes + unfair fails on every graded rollout; 20–120 min |

Step 2 starts only after Verify Solution passes; Step 3 only after Solution Quality passes. No run can be bought while any quality check reads FAIL.
An errored check is still charged; infra failures of runs are refunded automatically.

## 2. What a save makes stale

| You save | Goes stale | Notes |
|---|---|---|
| description only | prechecks, Scope Gate, DQ, SQ, RH, TQ, **all runs** | runs cannot be re-evaluated after a description edit |
| tests only | every check except SQ (if its pass is on the current solution) and the image; runs are **re-gradable** via Re-evaluation | the cheapest fix after a batch |
| solution | VS, Flakiness (with-solution), SQ, TQ, FP evidence; rollouts go back to pending | |
| Dockerfile | image + everything executed on it | |
| exact old bytes pushed back | old batch counts again, checks stale | |

- A save only cancels a check that is still QUEUED. Started checks finish on the old bytes and are charged.
- The page keeps only the latest job per check: save a verdict before pressing again.
- A new version LOCKS the previous one (one-way). Buy runs before locking.
- Agent line-up updates stale old runs too.

## 3. Reading the site: `scripts/fetch-info.py` (every tier)

The shipd CLI refuses Starter-tier accounts. `scripts/fetch-info.py` reads the same backend functions the CLI 0.4.3
reads, through the user's browser session, and writes the same JSON shapes. It is read-only by construction: it calls
backend queries only, plus `artifactProxy:fetchArtifact` (a download link for a run's files); any other call is
refused in code. The user logs in once (`--login`); the session lives in `.secrets/` and is never read by an agent.

| shipd CLI (not on Starter) | fetch-info.py |
|---|---|
| `shipd problems list [--status S]` | `fetch-info.py list [--status S]` |
| `shipd problems view <ID> --json` | `site/problem-view.json` |
| `shipd problems pull <ID> -d <dir>` | `site/pulled/` (+ `--adopt` fills missing local files, never overwrites) |
| `shipd problems versions <ID> --json` | `site/problem-versions.json` |
| `shipd checks view <ID> --json` | `site/checks-view.json` (+ `report.md`, `reports/*.md`) |
| `shipd checks wait <ID>` | `--wait [--interval S] [--timeout M]` |
| `shipd image status <ID> --json` | `site/image-status.json` |
| `shipd runs list <ID> --json` | `site/runs-list.json`, `runs-index.tsv`, `reports/runs.md` |
| `shipd runs download <ID> --run R --all-artifacts` | `--runs new` (default: current runs not downloaded yet), `current`, `all`, `<id,id>` |
| `shipd runs presets <ID> --json` | `site/runs-presets.json` |
| "after a push, pull and cmp" | `site/sync.md` (local upload files vs the site, byte for byte) |

Backend functions (Convex) it calls, with the CLI's arguments: `problems:getWithLatestVersion {problemId}`,
`problems:listVersions`, `problems:listByUser`, `stages:getValidationResults {itemId, versionId}`,
`scopeGate:getScopeGate`, `runDynamicChecks:getDynamicChecks`, `runDynamicChecks:getCheckOrder`,
`fpReview:getFpCheckForVersion` (Trial QA), `submissionReadiness:getSubmissionReadiness {problemId}`,
`runAgentRuns:getAgentRunCriteria`, `runAgentRuns:getAgentRuns`, `runAgentRuns:getRunPresets`,
`deliveryVerify:getSubmitVerification`, `dockerImage:getImageStatus | getLatestBuildJobForVersion | getImageBuildGate`,
`artifactProxy:getArtifactUrl` / `artifactProxy:fetchArtifact {jobId, artifactKey, versionId}`. The backend URL comes
from the public `https://shipd.ai/quests/olympus/api/cli/config`. If the site renames a function, `fetch-log.md` says
"not found"; run `fetch-info.py --discover` and update `fetch_all()`.

Writes (save, run a check, buy runs, Trial QA, submit) are done by the user on the site, and only when the user decides.
After any save, fetch again and read `sync.md`: every row should say identical (or same text).

## 4. Two Checks.json schemas

- `site/checks-view.json` (fetch-info.py) = CLI `checks view --json`: `version, prechecks, scopeGate, dynamicChecks, trialQa, readiness`.
- Site export: `readiness, prechecks, scopeGate, dynamicChecks, agentCriteria, orchestratorReview, fpReview, _loadErrors`.
`scripts/checks_summary.py` reads both.

## 5. Run verdict labels

`PASS_LEGITIMATE`, `PASS_VERIFIED`, `PASS_UNVERIFIED`, `FAIL_MISSED_REQUIREMENT` (fair), `FAIL_REGRESSION` (fair),
`FAIL_VERIFIED`, `FAIL_UNDOCUMENTED_REQUIREMENT` (**unfair → fix tests or text**), `FAIL_FALSE_PASS` (passed tests, did
not do the task → missing test), infra/early termination (excluded, refundable).
Each failing run should fall on 1–3 tests that map to sentences the description states plainly.

## 6. Plagiarism and novelty

- Idea-level read of solution summaries (distinct / similar idea / duplicate) + byte-level solution similarity (fail ≥ 0.9),
  including **your own archived drafts**. Empty an old draft before archiving it.
- When most older tasks on the repo read "similar idea", drop the repo even on a PASS.
- Prechecks on a draft with an empty test patch skip novelty items: probe with a sketch + smallest honest test file.
