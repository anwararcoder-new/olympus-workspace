---
name: olympus-solution
description: Implement the maintainer-quality reference (golden) solution for an Olympus problem (Stage 03), or solve an existing Olympus problem from its description. Use for Stage 03, Solution Quality findings, Verify Solution failures, and "solve this problem" requests.
---

# Reference solution (Stage 03)

Rules: `stages/03-solution.md`, official S1–S4, `reference/lessons-from-approved.md` §D.

## Two modes

- **Authoring mode** (our own problem): tests exist and are frozen; build the complete implementation of the description.
- **Solve mode** (user brings an existing problem: description + repo + commit, maybe tests): treat the description as the
  whole contract; work like a strong solver would — read every layer the promise crosses before editing; then run
  the repo's own suites and any provided tests.

## Workflow

1. Requirement-to-code ledger (`LEDGER.md` § Solution map): R# → public route → semantic owner → code → evidence.
2. Find the real architecture: semantic authority, every route to it (adapters, backends, sync/async, REST/MCP/CLI,
   serializers, recovery/reopen), generated sources and their generators.
3. Implement the invariant at the authority, then wire every route. Follow repo naming, errors, formatting, docs.
4. **SQ cross-product probe** before any upload: every named behaviour × every named mode on the reference
   (write it as a disposable script; for stateful stores also ~24 seeded random histories). Each wrong output = fix +
   a hidden test (back to Stage 02) that the old reference fails.
4b. **Parallel bookkeeping parity** — when the new path mirrors an existing one (disk vs memory, door A vs door B), list
   every field/statistic the existing path updates and every moment it does so (finish update, flush, close, rebuild),
   and match all of them (basex SQ: stale meta.size; U7 stale name stats).
4c. **SQ mock** — `skills/olympus-local-review` §SQ before the paid check.
5. Base-bug sweep: every boundary the text accepts, run at base on the reused path; a base bug that breaks your promise
   is yours to fix (and test).
6. Hygiene: no edits to pre-existing test files; CHANGELOG/docs where the repo expects them; formatter only on your
   lines; no AI-artifact comments, no speculative guards, no dead helpers; no `TODO`; no new deps unless required.
7. Validate: repo build + lint for touched modules; `test.sh base` and `new` green on test+solution tree; nearest
   regression suites; independence: solution-only tree builds.
8. Mutation gate run with Stage 02.

## Non-blocking notes

After SQ passes, do not change the solution to clear a non-blocking note (refactors, duplicated helpers): it stales SQ
and every rerun can raise a new blocking finding. Exception: a real correctness/determinism risk.

## Solution Quality findings

Reproduce each on the reference → if real, fix the governing cause (not the example) and add a test; if a false positive,
prove it and leave a one-line comment at that spot saying why it is safe. Check siblings of the same cause in the same save.
