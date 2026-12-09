# Stage 01 — Problem Description and Meta

> **Olympus update (Nov 2026) — read first.** Skill: `skills/olympus-description/SKILL.md`. Voice sample:
> `reference/prompt-style.md`. Calibration: `reference/approved/approved-descriptions.md`.
>
> - **≤ 10 requirements** (independently testable observable promises). Target 5–8. The site's Description Quality
>   check counts requirements by **form** and has failed texts at 16 sentences; aim ≤ 15 sentences, 200–340 words.
> - Always finish with the **humanizer** skill (embedded mode, author's sample as voice) and `scripts/desc_lint.py`.
>   Prechecks flag AI-looking text (hard wraps, em-dashes, wall-of-text, blank-line runs) and Description Quality flags
>   AI-written style, templated structure, redundancy, inferable information and prescriptive wording.
> - Write **WHAT, not HOW**: the goal, the visible behaviour, the public names tests call, the modes, the limits. A text
>   that hands over the method keeps Orion runs short (staff, 24 Nov) and endangers the Long Orion runs row (design for 300K). No hints.
> - No URLs (solvers cannot fetch). ASCII only. Category ∈ `bugfix`, `feature_request`, `refactor`.
> - Python repos installed non-editably: the description must state the exact test invocation.
> - Every code example in the text must run word for word as a hidden test. Every base quirk a test relies on is a sentence.
> - Once a batch exists, the description is frozen unless a fairness finding requires an edit (it stales every run).
> - **Dec 2026 Description Quality rules:** one singular purpose (no bundling unrelated changes to make it harder or
>   longer); no sequence-length hacking; clear instructions (no "you can / you may / optionally"); end behaviour only,
>   plus the necessary interface facts (function/command names and signatures for feature requests).
> - Open "parity" promises ("any series of commands ... identical results") invite endless Test Quality rounds; prefer
>   a closed promise, or sweep every family before the first TQ (`skills/olympus-local-review`).


## Mission

Turn one selected idea at one exact repository commit into a natural, complete GitHub-style issue.

Own only these public fields:

- **Title**
- **Category**
- **Description body**, which is the exact content of `meta.md`

The finished issue must tell a contributor what users should be able to do or observe while leaving repository-discoverable conventions and legitimate engineering choices open. It creates or changes no other problem artifact.

The three public fields are the complete outcome of this document. Keep private authoring workflow out of the public issue.

## Starting point

Begin with:

- `Stage 00 Record.md` and the selected entry in `Ideas Pool.md`;
- the isolated problem repository and its saved `Base Commit.txt`;
- any supplied title, category, or description draft.

Verify that the repository checkout and `Base Commit.txt` identify the exact commit selected by the recorded handoff. Once a problem has been created, do not refresh, advance, or replace that pin because the default branch moved. If the checkout, saved pin, selected idea, or pool entry disagree, stop and report the mismatch rather than silently choosing one.

The isolated checkout and `Base Commit.txt` are required supplied setup, not outputs owned by this stage. Return **BLOCKED** when either is absent. Read the current official contributor Guide and live Submission Criteria before choosing a category, applying a description limit, or relying on copied public-field rules. The Guide governs fixed issue and writing rules; live criteria govern current category vocabulary and displayed limits. Only an explicit newer official rule supersedes a fixed rule copied here.

Reuse the applicable repository and idea analysis already recorded. Reinspect the pinned source only as needed to understand the selected public behavior; do not repeat repository-wide idea discovery or ranking.

When a draft exists, preserve its supported public contract. Rewrite only what is unclear, incomplete, unnatural, redundant, unsupported, or too prescriptive. If the selected idea itself must change before a fair issue can be written, stop and state the exact unresolved user outcome instead of inventing a replacement.

## Core standard

The issue is complete only when all of these are true:

- It asks for one coherent repository capability or correction.
- It reads like a real issue from a maintainer who expects the contributor to inspect the repository.
- It is understandable from the pinned repository and public description together.
- It relies on maintained repository conventions wherever they already settle names, shapes, errors, defaults, compatibility, or ordinary behavior.
- It states every necessary new public choice that the selected outcome and repository cannot settle.
- Correctness is objectively observable from public behavior.
- All repository-consistent equivalent outcomes remain acceptable unless the selected idea or a named authority requires one result.
- It specifies public **WHAT**, not private **HOW**.
- It does not rely on hidden preferences, arbitrary distinctions, inaccessible material, or one favored implementation.

Completeness has priority over cosmetic brevity, but completeness does not mean describing everything the repository already teaches. Concision means removing prose that does not change the requested public outcome.

## Work in this order

1. Verify the selected idea, pool entry, checkout, and saved pin.
2. Reconstruct the pinned public behavior immediately surrounding the idea.
3. Build a private observable-contract ledger containing only causally relevant distinctions.
4. Classify each possible requirement by its public evidence.
5. Decide which behavior must be stated and which repository conventions should remain discoverable.
6. Draft the title, category, and description in natural project language, in the author's voice (`reference/prompt-style.md`).
6a. Run the humanizer skill in embedded mode and `scripts/desc_lint.py`; run one blind read by a fresh subagent that sees only the description and the clean repository.
7. Audit the complete issue from the maintainer, contributor, and alternative-implementation perspectives.
8. Write and freeze the exact three public artifacts.

Settle the public outcome before polishing individual sentences. Repeated local wording edits usually mean that an underlying scope or semantic choice remains unresolved.

---

# 1. Reconstruct the pinned truth

Read enough of the pinned repository to understand the selected idea from the project's perspective. Follow the public entry points, documentation, semantic authorities, neighboring behavior, and maintained conventions that determine what users observe.

Establish:

- the user-facing capability or correction being requested;
- the public entry points and routes genuinely affected;
- the project's terminology for the relevant concepts;
- the existing behavior or convention that the idea extends;
- the choices the repository already settles;
- any non-obvious interaction or preservation promise that the change can plausibly affect; and
- what counts as the same correct result when several repository-consistent approaches are possible.

Use maintained evidence at the exact saved pin. Do not import a signature, default, error rule, constant, format, or semantic quirk from memory, another version, another repository, or a preferred design.

Repository convention is the default authority for ordinary repository behavior. If nearby maintained code and public usage consistently establish how errors are represented, names are chosen, values are returned, compatibility is preserved, or a feature is integrated, expect the contributor to follow that convention. Do not restate it merely to make the issue exhaustive.

If the selected idea contains independent user outcomes that do not share one public promise, stop and state the precise scope conflict. Do not conceal separable work inside a broad paragraph.

---

# 2. Build the private observable-contract ledger

Before drafting, record the applicable parts of the public contract as transient working material. A distinction belongs in the ledger only when it can materially change the selected user outcome and is not already settled by maintained repository convention or an applicable authority. Do not create a generic edge-case cross-product, and do not paste the ledger into the issue.

## Outcome and scope

- State the requested user outcome in one sentence.
- Identify the inputs, triggers, and public routes genuinely in scope.
- Record only adjacent behavior a contributor could reasonably mistake as included.
- Decide whether correct results require one representation or allow semantic equivalents.

## Public surface

- Identify an existing public surface that locates the work.
- Record a new public name or shape only when the selected outcome actually requires one.
- Ask whether the repository already supplies a clear naming, signature, option, result, or error convention.
- When several repository-consistent public shapes would satisfy the same outcome, leave that choice open instead of selecting one for convenience.

## Semantics and boundaries

- State the governing behavior and invariant.
- Record empty, missing, repeated, malformed, equality, or numeric boundaries only when they change that behavior or expose two plausible outcomes.
- Consider ordering, precedence, identity, normalization, copying, and determinism only where users can observe them and the repository does not already settle them.
- Record failure behavior at the narrowest useful level. Prefer the repository's established error convention; require an exact error identity, value, or wording only when compatibility or the selected public outcome genuinely depends on it.

## State and integration

- Record mutation, side effects, atomicity, rollback, and visible state after success or failure where they matter.
- Consider concurrency, cancellation, retry, publication timing, persistence, recovery, and teardown only when the selected behavior makes their ordering observable.
- Identify interactions among affected public routes or representations.
- Preserve only non-obvious existing guarantees at a touched public boundary whose loss is a plausible consequence of the change.

## Public authority

- Identify any public language, protocol, format, or mathematical model that actually governs the outcome.
- Bound it to the applicable version, profile, or supported subset.
- Record repository-specific deviations and choices the authority leaves open.

## Engineering freedom

- Record which outputs and approaches are observably equivalent.
- Keep internal algorithms, storage, decomposition, synchronization, and control flow open.
- Decide whether an exact structural or wire representation is itself public behavior rather than assuming that it is.

---

# 3. Decide what the public issue must say

Give every prospective requirement one evidence basis:

| Basis | Meaning | Treatment |
|---|---|---|
| **SELECTED OUTCOME** | The behavior is essential to the idea the user selected. | State the observable outcome naturally. |
| **REPOSITORY** | Maintained evidence at the saved pin gives one stable, reasonably discoverable answer. | Rely on the repository and mention only enough scope to locate the promise. |
| **AUTHORITY** | A named public standard or model reproducibly settles the behavior. | Name only its applicable version or subset and any local deviation that matters. |
| **UNSUPPORTED** | The only basis is private preference, inaccessible material, conflicting analogues, or one favored design. | Remove it or leave repository-consistent outcomes open. |

A fact is not discoverable merely because it exists somewhere. Repository evidence is safe only when it is maintained at the saved pin, relevant to the selected area, reasonably reachable by a contributor, and has one defensible meaning.

Before calling two clauses redundant, remove one privately and construct the strongest repository-plausible implementation satisfying the remaining words. Delete the clause only when both versions admit the same observable outcomes. Keep the shortest natural clause that closes a real public distinction.

## Follow repository conventions without turning them into issue prose

Do not specify an exact error type, sentinel, message, status, return shape, method form, field spelling, default, ordering, or fallback merely because one imagined implementation or author preference uses it.

State such a detail only when at least one of these is true:

- the selected user outcome makes the detail observable and essential;
- maintained public behavior at the pin makes changing it a compatibility break;
- a named applicable authority fixes it uniquely; or
- contributors otherwise face multiple reasonable outcomes that are observably different and only one satisfies the selected idea.

When the repository already settles the detail, rely on it. When it does not and the user outcome accepts several forms, preserve that freedom. A newly chosen public identifier or shape is not automatically part of the issue; it becomes required only when callers need that exact surface or the selected idea expressly defines it.

General expectations such as returning errors normally, following existing patterns, cleaning up resources, or preserving unrelated behavior usually do not belong in the public body. Include a preservation or failure rule only when it identifies a concrete, non-obvious outcome that could reasonably regress.

## Use public authorities narrowly

Use an external authority only for the behavior its named version, profile, or subset actually settles. Never require blanket conformance when the repository supports only a bounded part. State local deviations and any essential choice left open by the authority.

A language, framework, library, or runtime default is not authority merely because one implementation produces it. Rely on it only when the repository or a named applicable authority establishes it as observable behavior.

## Preserve engineering freedom

State an objective semantic rule, compatibility model, or canonical representation only when users observe it. Leave traversal, storage, allocation, decomposition, algorithms, helpers, and internal pipeline choices open.

Do not forbid a library, data structure, or implementation technique merely to constrain approaches. A restriction is legitimate only when it expresses an authentic public project boundary such as compatibility, dependency, portability, licensing, or ownership.

---

# 4. Write a natural GitHub-style issue

Write from inside the project, as a maintainer addressing a contributor who already has the repository open.

- Open directly with the requested capability or corrected behavior. The first sentence must stand alone without the title.
- Use the project's own terminology and identify enough public context to locate the work.
- Group related behavior into short, cohesive paragraphs ordered by the capability's natural logic.
- State one governing rule instead of listing equivalent scenarios.
- Use exact identifiers and examples only when they close a necessary public ambiguity.
- Keep one stable term for each concept.
- State behavior definitely, without coaching the contributor toward an implementation.
- Expect ordinary repository exploration. Do not explain discoverable helpers, files, internal types, conventions, or architecture.
- Keep private authoring language, reasoning, evidence, and workflow out of the issue.

Use flowing prose without headings, general requirement lists, or code snippets. A compact list or table is allowed only when a closed, exact public inventory is itself the contract and prose would be less clear.

Do not prescribe files, private helpers, algorithms, data structures, traversal order, storage layout, synchronization, pipeline phases, or decomposition unless one is already a required public surface.

Do not turn ordinary repository conventions into requirements. In particular, avoid enumerating error categories, return forms, cleanup rules, routing behavior, lifecycle cases, or compatibility promises simply to sound complete. State only the non-obvious behavior that changes the selected public outcome.

Do not hide a genuinely necessary nondiscoverable choice behind coaching or hints. If the private analysis shows that capable contributors can reasonably choose observably different outcomes and only one fulfills the selected idea, state that outcome in the shortest natural sentence. Describe the behavior, not the mechanism.

Apply the current hard description limit (1,000 words including the title) and the kit's requirement cap (≤ 10 requirements; aim 5–8, ≤ 15 sentences, 200–340 words) when freezing the public fields. Treat softer length and concision guidance as editorial signals, not completion gates. Remove repetition, background, discoverable detail, and compressed boilerplate, but never delete a load-bearing public choice merely to satisfy a cosmetic brevity preference. If the coherent issue cannot fit the hard limit, stop and report the scope conflict instead of silently weakening it.

Keep the public issue self-contained. A stable link may provide natural supporting context, but it cannot substitute for behavior the issue needs to state, and the issue must remain understandable without opening it. A URL literal may also appear when that literal is itself part of the requested public input or output.

---

# 5. Set the exact public artifacts

## Title

Choose one short, one-line, natural, action-oriented title naming the real subsystem and user outcome. Avoid marketing language and generic titles that could fit unrelated repositories. The title summarizes the request; it must not carry exceptions or requirements missing from the body.

Write `Title.txt` with exactly that line and one trailing newline.

## Category

Choose the exact current available category that truthfully describes the repository's existing claim. The current vocabulary is `bugfix`, `feature_request`, `refactor` (an optimization whose visible behaviour is unchanged is `refactor`). Correcting or completing behavior the project already presents as supported is normally a bug fix; introducing a genuinely absent user capability is normally an enhancement, subject to the current form vocabulary.

Do not manipulate the issue wording to fit a preferred category. If the available values cannot be verified, stop and identify category as unresolved.

Write `Category.txt` with exactly the selected value and one trailing newline.

## Description

Write `meta.md` as valid UTF-8 containing exactly the public description body and one trailing newline. It contains:

- no repeated title;
- no category or front matter;
- no repository or commit metadata unless the public issue itself requires it; and
- no private ledger, evidence, workflow state, or editorial commentary.

The returned title, category, and description must be byte-for-byte consistent with these files.

---

# 6. Audit the complete issue

Read the full issue several ways before changing any sentence.

## Public-outcome read

- Is the requested user outcome immediately clear?
- Does each stated rule change an observable result?
- Are scope and necessary interactions settled without expanding into adjacent work?
- Are equivalent repository-consistent outcomes still allowed?

## Repository-convention read

- Did the issue restate a name, signature, error, default, format, lifecycle rule, or ordinary guarantee a contributor can reasonably discover?
- Did a private preference become a public requirement?
- Does any exact representation matter only because one imagined implementation uses it?
- Can discoverable detail be removed while leaving the selected outcome unchanged?

## WHAT-versus-HOW read

- Is every named item public or necessary to locate a public boundary?
- Can any file, helper, algorithm, storage, or pipeline instruction be replaced by the observable outcome it was protecting?
- Would a different repository-consistent implementation satisfying the same public promise remain valid?

## Cold-contributor read

For each dense or subtle clause, construct the two strongest interpretations supported by the description and pinned repository. Clarify only when both remain plausible and produce different public outcomes. Do not add tutorial prose merely because a careless reader could overlook maintained repository evidence.

## Naturalness read

- Does the issue ask for the work immediately?
- Does it sound like maintainer prose rather than documentation or a benchmark specification?
- Can rationale, repetition, discoverable detail, generic promises, and editorial asides be removed?
- Are paragraphs divided by the capability's semantics rather than formulaic sections?
- Does every example resolve ambiguity rather than repeat a rule?

Fix all substantiated defects together, then repeat the complete audit. Do not shorten or expand prose merely to satisfy a cosmetic or arbitrary formatting preference.

When an independent read-only review is useful, freeze the three public fields and ask one reviewer to perform these same reads against the exact pin. Reconcile concrete findings from the public evidence. The reviewer must not edit the shared draft while it is being judged or replace the primary public-evidence analysis.

---

# 7. Complete the issue

The public issue fields are complete when:

- the selected idea, pool entry, checkout, and saved pin agree;
- `Title.txt`, `Category.txt`, and `meta.md` exactly match the returned fields;
- the title, category, and body describe one coherent user outcome;
- the body is natural and complete when read with the pinned repository;
- repository conventions remain discoverable rather than copied into the issue;
- every essential nondiscoverable public choice is explicit;
- no private design preference has become a requirement;
- equivalent repository-consistent outcomes remain open.

Use exactly one private stage status:

- **COMPLETE** — the exact three public files exist and satisfy every completion condition above.
- **BLOCKED** — a required input, category, coherent public outcome, hard-limit resolution, or other owned decision is unresolved.

Return:

1. **Title:** the exact contents of `Title.txt` without its trailing newline.
2. **Category:** the exact contents of `Category.txt` without its trailing newline.
3. **Description body:** the exact contents of `meta.md` without its trailing newline.

Report the private completion status separately; never append it, the ledger, research, evidence, rationale, or audit notes to the public description.

When a required input or public outcome cannot be determined, return every unresolved item together, the competing outcomes, and the exact evidence or decision needed. Include a completed public field only when it remains valid under every outcome. Do not invent a replacement idea.
