---
name: olympus-description
description: Write or repair the Olympus task prompt (Title, Category, meta.md) in the author's own voice, with at most 10 requirements, WHAT-not-HOW, humanized, and lint-clean. Use for Stage 01 and for any Description Quality / AI-written / requirementCount / prescriptive finding.
---

# Olympus description (Stage 01)

Governing rules: `stages/01-problem-description.md`, `RULES.md` §2, `reference/long-horizon-300k.md` §2 and §5, `reference/quality-checks-playbook.md` §4.
Voice references: `reference/prompt-style.md` (the author's own hand-written description — the primary voice sample)
and `reference/approved/approved-descriptions.md` (16 accepted texts, 200–334 words).
Humanizer: `skills/humanizer/SKILL.md` (run in **embedded mode** with `reference/prompt-style.md` as the voice sample).

## Inputs you must have

- Stage 00 record + the selected idea, the pinned checkout, `Base Commit.txt`.
- The **family table** from Stage 00 (5–8 families, each with its observable outcome and the modes it spans).

## Workflow

0. **One purpose (Description Quality, Dec 2026).** Write the single purpose sentence first. Every requirement must be
   needed by it; delete any requirement whose removal leaves the purpose intact (that is bundling). Never add scope to
   make the task harder or longer (sequence-length hacking is a DQ fail).
1. **Requirement budget (hard: ≤ 10).** Write `LEDGER.md` § Requirements first: R1..Rn, each one independently
   testable observable promise. n ≤ 10, aim 5–8. Merge clauses that one test family proves together; cut anything
   the repository already settles. If the selected idea needs > 10, the idea is too broad: stop and go back to Stage 00
   (narrow the promise; never compress 14 asks into 10 dense sentences).
   Cover the four areas Shipd staff named, in this order of paragraphs, without headings: **core goal** (what it
   accomplishes, first sentence), **inputs and options** (public names/parameters tests call), **invariants and output**
   (what must hold and what users observe, across which modes), **constraints and edge cases** (invalid input, limits,
   what stays unchanged). Each area is 1–3 requirements.
2. **Map families to sentences.** Each requirement gets one natural sentence or one short paragraph. A family's
   edge cases go in that family's sentence as one general rule, not as an enumerated list.
3. **Draft in the author's voice** (see *Voice* below). Open with the ask. No headings, bullets, code blocks, URLs,
   em-dashes, or hard line wraps. One paragraph per line in the file.
4. **WHAT not HOW check** — strike any internal class, file, helper, algorithm, pipeline phase, or "the tricky part is…".
   Keep public names only when hidden tests compile/call them and the repo cannot supply them
   (exact signature in backticks, as `Database.forkResource(String resourceName, int revision, String newResourceName)`).
   Name **modes and consumers** (JSON and XML, every versioning type, REST, all targets) — that is WHAT and it lengthens runs.
5. **Hint check** — remove "X included", "note that", "make sure to", "be careful with". Each one shortens Orion.
5b. **Clarity check (DQ)** — no "you can", "you may", "feel free", "optionally", "ideally", "consider". State what must
   happen. For feature requests give the exact names/signatures hidden tests call; nothing else about the implementation.
5c. **Closed promise check** — a sentence like "any series of commands … returns identical results" is an open promise:
   Test Quality will find a new uncovered corner every round (basex: 5 rounds). Prefer naming the covered surfaces and
   modes; if a parity sentence is the natural contract, sweep its families before the first TQ (local-review §TQ).
   Keep a qualifier only when two strong readings exist and produce different public results.
6. **Humanizer pass** — apply `skills/humanizer/SKILL.md` in embedded mode with `reference/prompt-style.md` as the
   sample. Technical register: neutral and plain. Keep every name, number, bound, and condition exactly.
7. **Lint** — `python3 -I scripts/desc_lint.py <problem>/meta.md` must print `OK` (words 150–400 target, ≤ 1000 hard;
   ASCII; no URL/heading/bullet/code fence/em-dash/wrap; sentence count ≤ 16; requirement estimate ≤ 10; no AI stock words;
   no leak words).
7b. **DQ mock** — run `skills/olympus-local-review` §DQ; fix every major before upload.
8. **Blind read** — give a fresh subagent ONLY `meta.md` + the clean pinned repo path (no tests, no solution, no ledger).
   Ask: "List every behaviour you would implement and every point where you'd have to guess." Each UNSURE item that a
   test depends on → fix the sentence or drop the test. Record in `LEDGER.md` § Blind read.
9. **Cross with the reference** (once Stage 03 exists) — every clause × every named mode on the reference. A row where the
   reference disagrees with the words: fix the reference or the words before any save.
10. Freeze `Title.txt`, `Category.txt`, `meta.md` (one trailing newline each).

## Voice (derived from the author's sample and the accepted texts)

The author's sample (`reference/prompt-style.md`) shows the house style:

- Open with a direct ask or the observed gap: "Ensure the `X` maintains …", "I would like …", "Right now … and you can't …",
  "Sometimes you want to …". The first sentence stands alone without the title.
- **Define a few plain terms, then state the rules in those terms.** The sample defines *broken*, *resolved*, *shared*
  in one or two sentences each, then every later rule reuses those words. This is the strongest tool for keeping the
  requirement count low: one defined term replaces a list of cases.
- Short declarative sentences. Present or future tense ("will", "should", "is"). Conditions up front: "If …, it is …",
  "When set to `repair` …", "Calling this while … throws …".
- Allowed short follow-on fragments that extend the previous rule ("Including through a symbolic or hard link. Even if
  that file is outside the folder.") — use sparingly, max two in a text.
- Backticks only for real public identifiers, option values, and literals.
- No motivation essay, no "currently the repo lacks" preamble beyond one clause, no closing summary, no "This ensures…".
- Plain verbs: "is", "has", "will", "throws", "returns", "keeps". Not "leverages", "ensures robust", "seamlessly",
  "comprehensive", "facilitate", "crucial", "delve".
- Exceptions and error behaviour in one sentence per family: "A `revision` less than 1 … throws an
  `IllegalArgumentException`, and one less than or equal to … has no effect."
- Exact error message text never appears unless the repo already fixes it as a compatibility surface.

## Category

`bugfix` (repo claims it works and it doesn't), `feature_request` (absent capability), `refactor` (visible behaviour
unchanged; perf/memory/structure). Precheck "matches the selected category" fails with a suggested better category: follow it.

## Repair mode (DQ / precheck findings)

- `requirementCount` blocking: count sentences and asks; delete one whole sentence (lowest-value family) and re-map its
  tests to remaining sentences or delete those tests. A count fail with 0 majors may be re-pressed ONCE on identical bytes.
- AI-generated flag: re-run the humanizer against the **whole** text with the author's sample; rewrite from the ledger
  rather than patching phrases; after two flags change the method (shorter sentences, defined terms, the repo's own wording).
- "too prescriptive": replace each HOW clause with the observable outcome it protected.
- "inferable": delete what the repo already teaches.
- After a batch exists, do **not** edit the description unless a fairness finding requires it (it stales every run).
