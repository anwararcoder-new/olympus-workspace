# PLAYBOOK — from repo suggestion to an accepted Olympus problem (v2, 2026-12-09)

v2 changes: Vega optional (Orion ×4, Vega only if 0 Orion solves), design for 300K, new Description Quality rules,
local mocks of every paid review (`skills/olympus-local-review`) before each paid step, family sweeps.

The orchestrator follows this file step by step. Every step has a prompt (what the user pastes), the work, and a
**GATE**. Never start a step while the previous gate is red. Going back to step 2 is always cheaper than pushing a weak idea.

Status of each step goes in `workspace/problems/<slug>/LEDGER.md` § History (or the repo's `Stage 00 Record.md` before a
problem folder exists). Write a prediction in `LEDGER.md` § Predictions before every step that spends site tokens.

---

## Phase 1 — Repo and idea

### Step 1. Suggest repos
Prompt: `/olympus-scout suggest repos`
Work: `skills/olympus-repo-scout` §1; `scripts/repo_gate.py` on every candidate; latest `workspace/repos/SHORTLIST-*.md`.
**GATE:** chosen repo is ELIGIBLE · Java / Rust / C++ / Go preferred · no AI-tool folders or AI-restricting AGENTS.md ·
not a repo of the approved corpus · not mostly "similar idea" on the site (if known).

### Step 2. Ideas for the chosen repo (Stage 00)
Prompt:
```
/olympus-scout <owner/repo>
Search public forks and descendant projects for every idea first. Measure collapse risk with a disposable shortcut before calling anything LONG.
```
Work, in this order for each serious idea:
1. **Public implementations**: upstream PRs (open, merged, closed), issues, discussions, mailing lists, **forks and
   descendant projects**, other engines' ports into this repo. Any complete public implementation of the core → DISQUALIFIED.
2. **Collapse probes (two kinds)**: (a) the most mechanical shortcut (reuse/redirect existing code, a shim, one-route
   fix); (b) the **simplest independent design** (own structure that satisfies every sentence without reading the twin's
   layers). Either one reaching the outcome without a full context window of reading → SHORT → DISQUALIFIED.
   (`reference/long-horizon-300k.md` §3; basex run 3 solved in 240K with its own simpler design.)
2b. **One purpose test**: write the single purpose sentence; every family must be needed by it. Anything that only adds
   length or difficulty is bundling (Description Quality fails it).
3. Idea card (`templates/problem/IDEA-CARD.md`): oracle from the repo, closed surfaces × modes table, layers reworked,
   3 likely wrong solutions, 5–8 families with **≤ 10 requirements**, length forecast.
4. Disposable failing probe + passing control.
**GATE:** idea is AVAILABLE · forecast ≥ 330K = LONG (280–330K EDGE only with an explicit "one Orion quick check first" note) · one purpose ·
≤ 10 requirements · repo-produced oracle · probe red for the feature reason, control green.
If no idea passes: next repo (back to step 1).

### Step 3. Site probe: Prechecks (0.5) + Scope Gate (~4) before building anything
Prompt:
```
PLAYBOOK step 3 for <idea>. Build a complete skeleton draft for the site probe:
- Title, Category and a FULL first-draft description covering every requirement of the idea card
  (olympus-description voice rules; it gets polished in step 4). The Predicted Orion run length is computed
  from the title + description, so a short sketch would predict short.
- test.patch: test.sh (base/new) + one new test file with the hash containing the feature probe, red at base.
- Dockerfile from templates/docker, built and checked locally.
- solution.patch: a small, honest first piece of the real solution (never a shortcut).
Run the local gates, give me the upload set, and do not write the rest of the solution.
```
User uploads to a new draft, presses **Prechecks**; when they pass, presses **Scope Gate**; exports Checks.json →
`/olympus-iterate <file>`.
**GATE:** plagiarism not "duplicate" and not mostly "similar idea" · **Predicted Orion run length** shows no
"< 200K" warning · repo compliance PASS · **Scope Gate pass** (upstream, maintainer rulings, repo fit).
Any of them red → back to step 2. Spending ~4.5 tokens here saves the hours of steps 4–6 on a dead idea.

---

## Phase 2 — Build the problem

### Step 4. Description (Stage 01)
Prompt:
```
/olympus-new <owner/repo> <idea>
Start with Stage 01 only and stop after showing me the description, lint result and blind read.
```
Work: `skills/olympus-description` (humanizer with `reference/prompt-style.md`, `scripts/desc_lint.py`, blind read).
**GATE (user reads it):** one purpose · no "you can / you may / optionally" · end behaviour + necessary names/signatures only ·
local DQ mock (`olympus-local-review` §DQ) has no major · 200–340 words, prose only, no lists/headings/URLs · first sentence asks for the change ·
no internal names, no hints, no "the hard part" · every requirement has its sentence · blind read has no UNSURE item a
test will depend on · `desc_lint.py` OK. **This is the last cheap moment to change the text.**

### Step 5. Tests and reference solution (Stages 02–03)
Prompt:
```
Continue: Stage 02 and Stage 03. Run the SQ cross-product probe on the reference and the mutation gate. Show me the rule matrix, mutation gate table and base/new results.
```
**GATE:**
- `scripts/ledger_check.py` passes (every test mapped, every requirement tested, ≤ 10).
- Pristine + tests: `base` green; `new` red for every authored id for the feature reason (not only a compile error).
- Tests + solution: `base` and `new` green; `new` repeated 3× with identical results.
- Mutation gate: every family-A mutant dies on a named test; every family-B variant passes; the config-only and
  headline-path-only mutants die.
- Reference run on every named behaviour × every named mode with no wrong output.
- **Local mocks green** (`olympus-local-review`): SQ mock 0 blocking, TQ mock 0 surviving mutants, RH mock 0 working holes.
  Families swept on every axis in `reference/quality-checks-playbook.md` §7 (settings, lifecycle moments, routes,
  listings & metadata, errors, statistics).
- Solution leaves pre-existing tests alone (except mechanical maintenance kept out of `base`).

### Step 6. Patches, Docker, local gates (Stages 04–05)
Prompt:
```
Continue: Stage 04 and Stage 05, then run all local gates and give me the exact upload set with the fingerprint.
```
**GATE:** `/olympus-check <slug> --full` ends **LOCAL GREEN**. That covers `verify_patches.sh`, `leak_scan.py`,
`desc_lint.py`, `ledger_check.py`, the Docker build, Verify Tests, Verify Solution, Flakiness 6×, image hygiene,
rebuild-safe, and DQ/SQ/RH/TQ mocks current on these bytes. Needs docker; without it, stop and say UNPROVEN. Record
the upload fingerprint in LEDGER. Optional before step 9: the FAIR solve probe (olympus-local-check § FAIR).

---

## Phase 3 — Site

Before every upload: `/olympus-check <slug>` until LOCAL GREEN (it fixes and re-runs by itself and stops to ask
only for decisions that are yours).

One-time setup (the user): `python3 scripts/fetch-info.py --login` (a browser opens; log in; press ENTER).
First fetch for a problem: `python3 scripts/fetch-info.py --problem-dir workspace/problems/<slug> --url <challenge URL>`.

After every site step (checks finished, runs finished), paste:
```
/olympus-iterate <slug>
```
It runs `scripts/fetch-info.py --problem-dir workspace/problems/<slug>` (read-only: every check report, readiness,
Trial QA, image status, the runs list and every new run's files, plus `sync.md`), then reads `site/report.md`.
Add `--wait` when checks or runs are still going.
Work: `skills/olympus-site-iteration` → one evidence read, one root-cause map, one repair batch in a single save,
targeted sanity, new upload set, list of what went stale. Then the user repeats the step.

### Step 7. First upload: Prechecks → Scope Gate → Build Image
**GATE:** 5/5 prechecks (warnings read and accepted) · Scope Gate fresh pass · image built.
Scope Gate **drop** → the idea is dead; back to step 2 (never reword to get past it).

### Step 8. Quality checks
Step 1 (Verify Tests, Verify Solution, Flakiness, Task Prompt Quality) → Step 2 (Solution Quality, Reward Hacking) →
Step 3 (Test Quality).
**GATE:** all 7 PASS and not stale. Every finding is treated as a family: fix all siblings in the same save.
Before re-pressing a failed check, fix it locally and run `/olympus-check <slug>` until LOCAL GREEN. After each
upload, tell Claude so it runs `local_check.py mark-uploaded`. Once a check passes, don't change what it judged just to clear a
non-blocking note. If one sentence keeps producing TQ findings on new axes after two sweeps, stop and decide whether to
narrow it (a description edit) before any run exists.

### Step 9. Quick check — ONE Orion run
Before: write the prediction (solve? length? failing family?). After the run ends:
`/olympus-iterate <slug>` (fetches the run's trajectory, JUnit and logs into `site/agent-runs/<run id>/`, then reads them).
**GATE:**
- Solved without compaction, or solved below the bar → task too local: **stop**; rethink scope (natural, one purpose) before buying more.
- Solved compacted and ≥ the bar → continue (this may already be Road S's one solve).
- Failed fairly (on a stated sentence) and compacted → continue.
- Failed unfairly / environment → fix first.

### Step 10. Orion to 4 runs, then Vega only if needed
Prediction first. Buy Orion until there are 4 completed Orion runs. Then:
- 1 Orion solve, ≥ the bar → **Road S**: no Vega needed. Go to step 11.
- 0 Orion solves, all four ≥ the bar → **Road W**: buy Vega **one at a time** until one solves (stop-loss 4 Vega).
- ≥ 2 Orion solves, all long → too easy: fair test on what the solving runs skipped (tests-only, Re-evaluation), or
  dilute with more Orion runs only if near 25 %.
- Any Orion solve below the bar → blocked for this version.
**GATE (one road):**
- **Road S:** 4 Orion, exactly 1 solve, that solve ≥ the bar.
- **Road W:** 4 Orion, 0 solves, every Orion run ≥ the bar, ≥ 1 Vega solve.
- Every failing run misses 1–3 tests on sentences the description states plainly.
Repairs: Orion > 1/4 → one fair test on what the solving run skipped (tests-only save → Re-evaluation) ·
all runs fail the same test → wall: state it in the text or drop the test · undocumented-requirement fail → relax the test or add the sentence.

### Step 11. Before Trial QA
Prompt:
```
Run the Trial QA mock from skills/olympus-local-review on every graded run: probe every passing run against every sentence and compare its patch with the reference file by file; check every failing run's failed tests trace to a stated sentence. Tell me about any false pass or unfair fail.
```
**GATE:** no known false pass · every readiness row except Trial QA is green · runs current (not stale).
A false pass → add the smallest fair test, back to step 10.

### Step 12. Trial QA → Submit
Trial QA takes 20–120 minutes; save, edit and buy nothing while it runs. On failure: fix what the report names in one
round (reference fault / missing test / unfair test), back to step 10. On pass: if it says it could not review every
rollout, press it again (free). Then Submit with **no save in between** — Submit sends the latest version, and editing
a pending submission cancels it.

---

## Five rules that are never broken

1. No spending on a step while an earlier step is red.
2. One save per round; price what goes stale before saving (`reference/platform.md` §2).
3. Once runs exist, the description is frozen; fix with tests or the solution.
4. A written prediction before every paid step, scored after; a wrong prediction becomes a line in `reference/lessons-from-approved.md`.
5. When in doubt about an idea, go back to step 2.
