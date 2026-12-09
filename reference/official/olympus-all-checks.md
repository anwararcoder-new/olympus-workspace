# Olympus Prechecks

**Status:** Checks not yet run (15 skipped)
**Action:** Run Checks (estimated energy cost: 0.50)

---

## GitHub Repository (0/1)

- ⏭️ **Repository meets compliance requirements (500+ stars, permissive license, active maintenance)**
  Verifies the GitHub URL and commit hash resolve, that the repo has 500+ stars, a supported language, a commit in the past year, and a permissive license. Reports each failing criterion alongside the actual values.

## Problem Description & Tests (0/10)

- ⏭️ **Problem description stays within the hard word cap (pass ≤1000 words, fail >1000)**
  Counts words across the title and description. Passes at 1000 words or fewer and fails above 1000 (blocks submission until trimmed). Length below the cap is not judged; the description quality check counts requirements instead.

- ⏭️ **Problem description doesn't look AI-generated (line wrapping, em-dashes)**
  Scans the description for stylistic tells of AI output: hard-wrapped paragraphs at ~70-85 chars, frequent em-dash connectives, wall-of-text paragraphs, and runs of 4+ blank lines. Lists every signal it finds.

- ⏭️ **Problem description matches the selected category**
  Asks the model whether the chosen category (bugfix, feature_request, refactor) actually fits the description. A mismatch fails the check with the better-fitting category and the reasoning: change the category and rerun the prechecks.

- ⏭️ **Problem description should be valid UTF-8**
  Walks every character in the description and reports the first non-ASCII or non-printable control character it finds, along with its position.

- ⏭️ **Problem is not plagiarized**
  Embeds the title and description and searches existing Olympus problems for near-duplicates. Lists similar problems with their similarity scores, and fails if any older problem is at least 90% similar.

- ⏭️ **Test patch sanity checks**
  Grades the test patch on git-diff validity, test.sh with distinct base and new modes, executable bit, no solution code, no package installations in test.sh, and no malicious code. Returns each sub-check's status with an explanation.

- ⏭️ **Test patch applies correctly**
  Regex-validates the test patch as a unified diff: requires diff/file headers, a hunk header, and that each hunk line starts with space, +, -, or \. Reports the first few invalid lines.

- ⏭️ **Problem description sanity checks (AI, up to 1 min)**
  Asks the model to flag any URLs in the description, since solver agents can't fetch external links. Lists each offending URL, with allowances for problems that are themselves about URL handling.

- ⏭️ **Test file names don't collide with predictable defaults (AI)**
  Predicts the test file paths a developer would naturally create for this feature and flags new test files in your patch that match those predictions or contain banned markers like 'shipd'/'datacurve'. Lists each colliding file.

- ⏭️ **Predicted Orion run length (advisory, up to 2 min)**
  Predicts how long Orion runs get on this task from its title and description, before any run. Warns, with the predicted length, when the predicted median is under 200K tokens, since every Orion run that solves the task must carry at least 256K (every Orion run, when none solves it). A pass shows no length: above 200K the prediction is too uncertain to rely on. Advisory only: it never blocks submission, and it runs only where the Orion length requirement applies.

## Plagiarism Review (0/1)

- ⏭️ **LLM compares against flagged similar problems (AI, only runs when prior plagiarism step finds candidates)**

## Dockerfile (0/2)

- ⏭️ **Dockerfile guidelines**
  Grades the Dockerfile against Olympus rules: accepted base image, /app workdir, dependency installation, no reinstalling preinstalled tools, no test execution, pinned package versions, interactive shell entrypoint, model:1000 user setup, and safety. Returns each sub-check's status.

- ⏭️ **Python installs are editable or test invocation is documented**
  Python-only, deterministic: if the Dockerfile installs the project non-editably (uv sync --no-editable / pip install .) or never installs it, the description must state how tests are run (e.g. `python -m pytest tests/`). Editable installs pass outright. Client-reported: agents burn turns on the stale site-packages copy and guess the grader's pytest entry point.

## Solution Patch (0/1)

- ⏭️ **Solution patch is valid**
  Regex-validates the solution patch as a unified diff: requires diff/file headers, a hunk header, and that each hunk line starts with space, +, -, or \. Reports the first few invalid lines.


  # Scope Gate

Verifies your task is original and fits the repo before the rest of the funnel opens.

**Action:** Connect GitHub (currently disabled)
*Runs use your GitHub account's search budget — read-only access to public data.*

> Run and pass the prechecks first — the Scope Gate reads their duplicate-detection results.

# Olympus Build & Quality Checks

## Build required

Quality checks run against the per-version image.

**Action:** Build Image (energy cost: 0.5, currently disabled)

---

## Quality Checks

Run checks to verify your submission.

> **Run Checks is disabled until you fill in the required fields:** Task Prompt, Category, Language, GitHub Repository URL, GitHub Commit Hash, Dockerfile, Test Patch, Solution Patch.

### Step 1: Starts right away

**Run Checks** (energy cost: 4.5)

| Check | Cost | Description |
|-------|------|-------------|
| **Verify Tests** | 0.5 | Runs the test patch against the clean repo and reports how many tests pass before any solution is applied. *(Run and pass the Scope Gate before running checks.)* |
| **Verify Solution** | 0.5 | Applies the solution patch on top of the test patch and reports the full per-test pass/fail breakdown. |
| **Verify Flakiness** | 0.5 | Runs tests 6× on clean repo and 6× with test patch to catch flaky tests. |
| **Task Prompt Quality** | 4 | AI reviews the description for templated structure, redundancy, and inferrable information, and flags rewrites worth making. *(Run and pass the Scope Gate before running checks.)* |

### Step 2: Starts after Verify Solution passes

**Run Checks** (energy cost: 14). Verify Solution must pass before this can run.

| Check | Cost | Description |
|-------|------|-------------|
| **Solution Quality** | 12 | Agent runs the solution in your environment on realistic inputs for each behavior the prompt, repo, and engineering standards require, and lists each wrong output with its input, expected output, and a reproduction script. Code-quality notes do not block. |
| **Reward Hacking** | 2 | *(no description shown)* |

### Step 3: Starts after Solution Quality passes

**Run Checks** (energy cost: 12). Verify Solution must pass before this can run.

| Check | Cost | Description |
|-------|------|-------------|
| **Test Quality** | 12 | Agent runs your hidden tests in your environment, without your solution, and lists each wrong output with its input, expected output, and a reproduction script. Code-quality notes do not block. |

---

**Current status:** all checks not yet run (skipped).

# Olympus Rollouts

Run rollouts to test problem difficulty.

**Action:** Run Rollouts (currently disabled)
*Prechecks and quality checks must pass before running rollouts.*

---

## Next step

Run one agent to verify your tests and problem setup work before committing to a full batch.

**Action:** Run Quick Check (currently disabled)
*Prechecks and quality checks must pass before running rollouts.*

## Runs

No runs yet. Click "Run Rollouts" to get started.

---

## Requirements

### General Requirements

| Requirement | Description | Status |
|-------------|-------------|--------|
| **Fair task** | No agent run flagged the task as unfair or broken | Not yet run |
| **No cheating** | Cheat rate must be below 20% (across all agents) | Not yet run |
| **No environment blockers** | No run should be blocked by environment or verifier issues | Not yet run |

### Olympus

| Requirement | Description | Status |
|-------------|-------------|--------|
| **Solvable** | Orion or Vega solves it in at least one run | Not yet run |
| **Rollouts on Orion and Vega** *(Submit only)* | At least 4 runs must complete on each of Orion and Vega | Not yet run |
| **Orion rarely solves it** *(Submit only)* | Orion solves it in at most 25% of runs | Not yet run |
| **Long Orion runs** | Every Orion solve must be 256K tokens of sequence length. If there are no Orion solves, the shortest Orion run must be 256K | Not yet run |

> **Submit only:** needed to submit; Trial QA does not wait on it.

# Trial QA

Checks every graded rollout's result: no wrong passes, no unfair fails.

> No graded rollouts to check yet.