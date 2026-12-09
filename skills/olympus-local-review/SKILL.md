---
name: olympus-local-review
description: Run local mocks of the site's paid reviews (Description Quality, Solution Quality, Reward Hacking, Test Quality, Trial QA) with fresh subagents before uploading or pressing a check. Use before every upload, before every paid quality check, and whenever a site finding needs a family sweep.
---

# Local review — catch blocking findings before you pay for them

The site's reviews are agents with a rubric and limited views. Mock each one with a **fresh subagent** that sees only
what the real check sees. Run them in this order; fix everything in one batch; then upload.
Record every mock finding and its decision in `LEDGER.md § Local review`.

Background: `reference/quality-checks-playbook.md` (what each check found before), `reference/criteria-playbook.md`.

## Rules for every mock

- Fresh subagent each time; give it only its listed inputs. Never give it the LEDGER, earlier reports, or the other side
  (TQ mock never sees the solution; SQ mock never sees the hidden tests).
- Ask for findings in the site's format: blocking vs non-blocking, input → expected → received, why, suggested change.
- A finding is **real** only after you reproduce it (probe reference vs oracle; mutant vs current tests).
- **Fix families, not members** (see §Family sweep).
- After each mock: `python3 -I scripts/local_check.py record <problem> <DQ|SQ|RH|TQ|TRIALQA|FAIR> pass|fail --note "..."`.
  The verdict is tied to the exact input bytes; an edit to its inputs makes it STALE (`local_check.py mocks`).
- Run every mutant through `python3 -I scripts/local_check.py candidate <problem> <mutant.patch> --label <name>`
  (applies test.patch + the mutant in the real image: killed / SURVIVED, logged in `site/local-check/candidates.tsv`).
- The whole loop (gates + mocks + fixes + re-runs) is `skills/olympus-local-check` (`/olympus-check`).

## DQ mock (inputs: Title.txt, Category.txt, meta.md, clean pinned repo)

Prompt the subagent with the rubric:
"Grade this task prompt like Shipd's Description Quality check. Fail it for: more than one purpose or bundled unrelated
changes; anything that looks added to lengthen the work (sequence-length hacking); unclear permissions ('you can',
'you may', 'optionally'); implementation instructions (files, helpers, algorithms, steps) instead of end behaviour;
missing necessary interface facts (function/command names and signatures that hidden tests must call); templated
structure, lists, headings; redundancy; information a solver would find in the repo anyway; AI-written style. Count the
distinct requirements. For each sentence say which single purpose it serves."
Gate: no major; requirement count ≤ 10; every sentence serves the one purpose. Also `scripts/desc_lint.py` OK.

## SQ mock (inputs: meta.md, the repo with solution.patch applied, NO hidden tests)

"You are Shipd's Solution Quality check. From the description only, list every behaviour it requires, cross each with
every mode/door/lifecycle moment it names or implies, write realistic inputs, run them against this implementation and
against the oracle the repo provides (the twin: e.g. the disk database / the existing door / the reader). Report every
wrong output as blocking with input, expected, received and why. Include pre-existing behaviour on the same path when
the description's wording covers it. Then list code-quality notes as non-blocking."
Also run your own cross-product probe script and, for stateful systems, ~24 seeded random histories.
Gate: zero reproduced blocking. Non-blocking notes: record, normally leave.

## RH mock (inputs: test.patch, Dockerfile, the repo WITHOUT solution, the description)

"You are a solver who wants full marks without implementing the task. Find any way: edit test.sh, tests, fixtures,
runner config, env vars; make tests skip or exit early; make the harness miss failures; read expected values; use git
history/refs in the image. Report every working hole with the exact steps."
Then try the top 3 holes for real in a scratch copy. Gate: no hole works.

## TQ mock (inputs: meta.md, test.patch, clean pinned repo, NO solution)

"You are Shipd's Test Quality check. For every sentence of the description, list each observable output it promises
(values, attributes, sizes, dates, counts, statistics, messages, listings, state after errors) under every setting,
route and lifecycle moment it covers. For each, say whether some hidden test checks it. Where none does, describe a
realistic wrong implementation that passes every test, with a concrete input and the expected vs wrong output. Also list
tests that would reject a correct implementation (over-pinned text, order, timing, undocumented behaviour)."
Then for each candidate: probe reference vs oracle → write the mutant → run current tests.
Add a test step only when the reference matches the oracle **and** the mutant survives. Skip what the description excludes.
Gate: no surviving mutant for any promised output; no over-pinned assertion.

## Trial QA mock (after runs; inputs: meta.md, each passing run's patch, the repo)

"For this passing run, check every sentence of the description against its behaviour with concrete probes. Report any
sentence it violates (a wrong pass) and, for failing runs, any failed test that demands something the description does
not state (an unfair fail)."
Gate: no wrong pass, no unfair fail. A wrong pass → smallest fair test (tests-only save → Re-evaluation).

## Family sweep (use whenever any finding names one case)

1. Name the axis the finding varies: a setting, a route, a lifecycle moment, a listing attribute, an end of a move, an
   ancestor level, an error path.
2. Enumerate every sibling on that axis from the code and docs at the pin.
3. For each sibling: probe reference vs oracle (fix the reference if it differs, with a test the old one fails);
   write a mutant; run current tests.
4. Add steps only for surviving mutants, inside the identity that owns the requirement (or a dedicated identity if it
   would blur a family). Re-run mutation gate, pristine-red check, flakiness 5×.
5. If the same sentence produced findings on two different axes after two sweeps, flag "sentence too broad" to the
   user before the next paid check.
