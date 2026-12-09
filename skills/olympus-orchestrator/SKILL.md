---
name: olympus-orchestrator
description: Drive the full Olympus pipeline end to end - suggest an eligible repo, pick a long-horizon idea, author the problem (description, tests, solution, patches, Dockerfile), then iterate on site checks and agent runs until acceptance. Use when the user asks to make a new Olympus problem, continue one, or "do everything".
---

# Olympus orchestrator

Load `CLAUDE.md`, `PLAYBOOK.md`, `RULES.md`, `reference/long-horizon-300k.md`, `reference/criteria-playbook.md`, `reference/quality-checks-playbook.md` first. `PLAYBOOK.md` is authoritative for step order and gates; the phases below summarize it. Then run the stages in order, each with its skill.
Keep one task list item per stage. Stop at every point that spends site tokens and ask the user.

## Phase A — Repo and idea (Stage 00, skill `olympus-repo-scout`)

1. If the user gave no repo: shortlist 5–8 candidates (`scripts/repo_gate.py` on each), favour Java/Rust/C++/Go
   repos with deep multi-layer architecture and few existing Olympus tasks. Present a ranked table with the
   reason each could produce LONG runs. Let the user pick (or pick the top one if they said "you choose").
2. Build `Stage 00 Record.md` and `Ideas Pool.md`. Every AVAILABLE idea has: absence proof, upstream clearance,
   maintainer alignment, failing probe + passing control, family table (≤ 10 requirements), near-solution matrix,
   oracle from the repo, **length verdict** (LONG / EDGE / SHORT).
3. Present the top 3 ideas to the user with: one-line outcome, families, layers reworked, length verdict, risks.

## Phase B — Author (Stages 01–05)

4. `bash scripts/new_problem.sh <slug> <github-url> <sha>` — isolated clone + skeleton + random test hash.
5. Stage 01 — `olympus-description`. Show the user the draft + lint result + blind-read result before going on.
6. Stage 02 — `olympus-tests`. Rule matrix complete; base green, new red for the intended reason.
7. Stage 03 — `olympus-solution`. Base + new green; SQ cross-product probe; mutation gate.
8. Stage 02/03 loop until the mutation gate is clean (A dies on a named test, B passes).
9. Stage 04 — `olympus-patch-export`. Stage 05 — `olympus-docker` (4 offline non-root cells if docker is available;
   otherwise state exactly what was not proven).
10. Final local gates (`CLAUDE.md` § Local gates) and `scripts/fingerprint.py`. Hand the user the exact upload set.

## Phase C — Site (Stage 06, skills `olympus-site-iteration`, `olympus-run-reader`)

11. Recommend the press order: prechecks → Scope Gate → Build Image → Step 1 → Step 2 → Step 3 → Quick check (1 Orion) →
    Orion to 4 runs → (Vega one at a time only if 0 Orion solves) → Trial QA → Submit. Before every upload run `/olympus-check` (skills/olympus-local-check) until LOCAL GREEN; before every paid check the matching mock must be current (`local_check.py mocks`). The user presses on the site; read the results with `scripts/fetch-info.py` (`/olympus-fetch`).
12. For every export the user brings back: `scripts/checks_summary.py` / `scripts/runs_summary.py`, then Stage 06:
    one evidence read → one root-cause map → one repair batch → targeted sanity → new upload set → stop.
13. Before Trial QA: every passing run probed against every sentence; road S or W confirmed from live numbers.

## Predictions (write before every paid step, score after)

Append to `LEDGER.md` § Predictions: expected verdicts / solves / shortest Orion length / which family fails. A wrong
prediction becomes a lesson line in `reference/lessons-from-approved.md` (§ "Kit additions") the same session.
