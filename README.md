# Olympus AI-Kit

A workspace for Claude (Claude Code, or Claude with file access) that takes a Shipd **Olympus** problem from
"which repo?" to "accepted", following the Nov 2026 rules: Scope Gate, the 7 quality checks, Trial QA, and the
**Long Orion runs** row (design for 300K).

## Setup (once)

```bash
unzip olympus-kit.zip && cd olympus-kit
bash install.sh            # links skills into .claude/skills, copies CLAUDE.md to AGENTS.md, checks tools
gh auth login              # for scripts/repo_gate.py and upstream searches
pip install playwright && playwright install chromium   # for scripts/fetch-info.py (or have Chrome/Edge installed)
python3 scripts/fetch-info.py --login                   # log in to Shipd once in the browser window, press ENTER
```

`fetch-info.py` replaces the shipd CLI (which refuses Starter-tier accounts) for everything the kit reads: checks,
readiness, Trial QA, runs and run files, and the saved content. It is read-only. Your login is saved in `.secrets/`;
keep that folder private (it is git-ignored). Docker (Docker Desktop on Windows/macOS) is needed for
`/olympus-check`. On Windows, run the kit from WSL or Git Bash (the `.sh` scripts need bash); in a plain Windows
terminal use `python` where this file says `python3`.

Open the folder in Claude Code (`claude` in this directory). `CLAUDE.md` loads automatically.

## Use

Follow `PLAYBOOK.md`: 12 steps from repo suggestion to submit, each with the prompt to paste and a gate.


| You want | Say / run |
|---|---|
| A repo suggestion | `/olympus-scout suggest repos` (or "suggest a repo for Olympus") |
| Ideas for a repo | `/olympus-scout owner/repo` |
| Build a problem from an idea | `/olympus-new <repo> <idea name>` |
| Just the description | `/olympus-describe <problem slug>` |
| Solve an existing problem | `/olympus-solve <path or paste of description + repo + commit>` |
| Mock the paid checks locally (DQ/SQ/RH/TQ/Trial QA) | `/olympus-review <problem slug>` |
| Run EVERYTHING locally, fix, re-run until green (before every upload) | `/olympus-check <problem slug>` |
| See where a problem stands on the site (read-only) | `/olympus-fetch <problem slug> [challenge URL the first time]` |
| Read site checks / runs and fix | `/olympus-iterate <problem slug>` |
| Everything | "use the olympus-orchestrator skill and make a new problem" |

## What is inside

```
CLAUDE.md                 operating instructions (entry point)
CHANGELOG.md              what changed (Dec 2026) and how to move your existing workspace into this kit
PLAYBOOK.md               12 steps with prompts and gates, from repo suggestion to submit
RULES.md                  the bar and every hard number, one page
stages/00..06             the seven stage procedures, updated for the Nov 2026 platform
skills/                   olympus-* skills (one per stage + orchestrator + run reader + local-review + local-check)
                          and humanizer (MIT, blader/humanizer)
.claude/commands/         /olympus-scout, -new, -describe, -solve, -review, -check, -fetch, -iterate
reference/
  long-horizon-300k.md    how to get every Orion solve past 300K (read before choosing an idea)
  long-horizon-256k.md    the earlier version (still valid background)
  criteria-playbook.md    every readiness row: how accepted tasks passed it
  quality-checks-playbook.md  every quality check: past findings, local mock, one-round repair
  platform.md             checks, prices, what a save makes stale, reading the site (fetch-info.py), schemas, verdict labels
  lessons-from-approved.md  field lessons from 16 accepted problems + the 17-version hibernate history
  prompt-style.md         your own description: the voice sample for every description
  approved/               approved-descriptions.md (16 texts) + corpus/ (patches, Dockerfiles, checks, lessons)
  official/               olympus-docs.md, olympus-all-checks.md (authoritative)
templates/
  problem/                IDEA-CARD, LEDGER, Stage 00 Record, Ideas Pool, Title, Category
  test-sh/                test.sh.template + language blocks (Go, Rust, Gradle, Maven, pytest, vitest/jest, C++)
  docker/                 Dockerfile per base image
scripts/
  repo_gate.py            stars / licence / activity / language / AI-tool folders / verdict
  new_problem.sh          isolated pinned clone + skeleton + random test hash
  desc_lint.py            prechecks + kit rules on meta.md (ASCII, URLs, lists, dashes, wraps, sentences, hints, AI words)
  ledger_check.py         <= 10 requirements, every test in the rule matrix, every requirement tested
  leak_scan.py            banned words, hashless test names, solution touching existing tests, test.sh mode, installs
  export_patches.sh       owner-based export through a temporary index
  verify_patches.sh       4 reconstructions, modes, 6 MB, overlap, whitespace, leak scan
  junit_check.py          truthful/complete JUnit, all-fail / all-pass expectations
  local_gate.sh           docker build + 4 offline uid-1000 cells
  local_check.py          ALL local gates in one report (prechecks mirror, build, VT, VS, flakiness, image hygiene,
                          rebuild-safe, mock status); `candidate` runs a mutant or solve probe; `mark-uploaded`
  fingerprint.py          upload fingerprint
  fetch-info.py           read-only site reader (replaces the shipd CLI): checks, runs, run files, saved content, sync
  checks_summary.py       site/checks-view.json (or an older export) -> readable verdicts and findings
  runs_summary.py         runs -> roads S/W, the length bar (default 300K), failing-test families, unfair/false-pass signals
workspace/                repos/ (Stage 00) and problems/ (Stage 01+) live here
```

## The kit's own rules on top of Shipd's

- At most **10 requirements** per problem (5–8 families is the sweet spot).
- Every description goes through the **humanizer** skill with your `prompt-style.md` as the voice, then `desc_lint.py`.
- No idea is AVAILABLE without a **length verdict** (LONG, or EDGE with a one-Orion quick check first).
- Nothing that spends tokens on the site happens unless you ask for that exact action. The kit only reads the site.
- Before every upload: `/olympus-check <slug>` until LOCAL GREEN.

The approved corpus contains hidden tests and reference solutions. Keep it out of any solver's checkout, image or prompt.
