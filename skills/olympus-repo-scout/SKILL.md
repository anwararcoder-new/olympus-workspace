---
name: olympus-repo-scout
description: Suggest eligible GitHub repositories for Olympus and build a ranked pool of long-horizon, fresh, fair problem ideas (Stage 00). Use when the user asks for a repo to work on, ideas for a repo, or to validate a repo/idea.
---

# Repo scout and idea pool (Stage 00)

Rules: `stages/00-repository-and-idea.md` (full procedure), `RULES.md` §2, `reference/long-horizon-300k.md` §3 (both collapse probes),
`reference/lessons-from-approved.md` §A.

## 1. Find candidate repos

Search (GitHub search via `gh search repos` / `gh api`, web search) with these filters:
- language Java, Rust, C++, Go first; Python/TS only with an unusually deep multi-layer engine;
- ≥ 500 stars (≈ 500–15k is the sweet spot; famous repos are crowded), pushed in the last 12 months, allowed licence;
- the repo **is an engine**: database/storage, compiler/interpreter/query language, VM, protocol stack, build tool,
  serializer, scheduler, ORM, rules engine, CRDT, search index. Layers that must agree are where long runs come from;
- open maintainer-filed feature issues and roadmap items;
- no AI-tool folders at root (`.claude`, `.agents`, `.codex`, `.cursor`, `AGENTS.md` that tells AIs to refuse);
- not obviously saturated with Olympus tasks (the Scope Gate/plagiarism will tell; "similar idea" on most older tasks → drop).

Run `python3 -I scripts/repo_gate.py <owner>/<repo>` for each. It reports stars, licence SPDX, last push, archived,
language, AI-tool folders, and a verdict. Present a ranked table: repo, language, stars, licence, why it can produce
LONG runs (name the layers), risks.

## 2. Clone and map

`git clone` full history into `workspace/repos/<owner>__<repo>/checkout`; record the default-branch head SHA and time.
Map the semantic seams (Stage 00 §2 table). Read CONTRIBUTING, docs, architecture notes, the issue tracker.

## 3. Generate ideas

Prefer the three shapes where the repo is its own oracle (lessons §A): an operation equal to a sequence of existing
ones without their side effects; a second door that must answer what the first answers; a writer whose output the
repo's reader returns unchanged. Also: a coherent standard/protocol subset, an optimization with unchanged results
across every shape (`refactor`), a deep correctness repair across layers (`bugfix`).

For each serious idea fill the template `templates/problem/IDEA-CARD.md`:
outcome · oracle (G1) · closed surfaces × modes table (G2) · layers reworked (G3) · 3 likely wrong solutions + the
sentence/test that kills each (G4) · 5–8 families, ≤ 10 requirements (G5) · upstream + plagiarism risk (G6) ·
**length forecast** (long-horizon-300k §3, LONG ≥ 330K) with **both collapse probes** (reuse shim; simplest independent
design) · the single purpose sentence (no bundling) · disposable failing probe + passing control.

## 4. Clear upstream

First search **public forks and descendant projects** for an implementation of the idea (this killed goja `using`
and wazero multi-memory). Then measure collapse with a disposable shortcut (PLAYBOOK step 2).


`gh search prs/issues --repo <o>/<r> "<synonyms>" --state all`, read bodies and reviews, Discussions, closed/unmerged
PRs (a closed PR that implements it rules it out), maintainer rulings, things removed on purpose. Record links + quotes.

## 5. Disposition and ranking

AVAILABLE only if: absent at head, upstream-clear, fits the repo, probe-confirmed, oracle from the repo, ≤ 10
requirements, and length verdict LONG (or EDGE with a "quick-check first" note). Rank by: length confidence, oracle
strength, family spread, fairness (no author-invented policies), upstream risk.

Output to the user: top 3 ideas, each 4–6 lines (outcome, families, layers, length verdict, main risk).
