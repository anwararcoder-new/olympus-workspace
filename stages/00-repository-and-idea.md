# Stage 00 — Repository and Idea Eligibility

> **Olympus update (Nov 2026) — read first.** This stage now also owns the two decisions that most often sink a task
> on the current bar: **length** and **requirement count**. Numbers live in `RULES.md`; the playbook is
> `reference/long-horizon-256k.md`; field lessons are `reference/lessons-from-approved.md` §A.
>
> - An idea is **AVAILABLE** only with a recorded **length verdict** of LONG (or EDGE with a "one Orion quick-check
>   first" note). SHORT ideas are DISQUALIFIED as "cannot reach the Long Orion runs bar without padding".
> - Every AVAILABLE idea carries a **family table**: 5–8 families, **≤ 10 requirements** (kit hard rule). An idea that
>   needs more is narrowed here or disqualified; never compressed later.
> - Answer the six questions (G1 answer key from the repo, G2 closed surfaces × modes, G3 depth, G4 the miss, G5 families,
>   G6 allowed and new) in the idea card (`templates/problem/IDEA-CARD.md`).
> - Repo box adds live gates beyond the static table: block list, per-repo and per-contributor task caps, **AI-tool
>   folders at the repo root** (`.claude`, `.agents`, `.codex`, `.cursor`…), and an AGENTS.md that tells AIs to stop.
> - The site **Scope Gate** re-checks upstream PRs/issues/discussions, maintainer rejections, removed-on-purpose
>   features, repo fit and overlap with other submissions. Do this homework here so the gate is a formality.
> - Prefer Java, Rust, C++, Go engines with ≥ 2 layers that must be reworked. Python/JS rarely reach the bar (design for 300K).
> - Start from maintainer-filed issues and roadmaps; search your own pool for parked ideas first.
> - **Dec 2026:** design for 300K (`reference/long-horizon-300k.md`): LONG needs a forecast ≥ 330K and must survive both
>   collapse probes (reuse shim; simplest independent design). One purpose only: Description Quality now fails bundled
>   or length-padded tasks.


## Mission

Analyze one eligible repository at the latest commit on its current canonical default branch and maintain a deep, ranked pool of repository-fitting ideas with meaningful semantic depth and credible hard-but-fair difficulty.

Finish with one repository disposition and one disposition for every serious idea:

- **ELIGIBLE** — the repository passes every hard gate at the refreshed head.
- **HOLD** — one or more named unresolved facts could reverse repository eligibility.
- **REJECT** — a hard repository blocker is confirmed.
- **AVAILABLE** — the idea is absent, repository-fitting, upstream-cleared, objectively observable, probe-confirmed at the refreshed head, and worth retaining as a selectable problem idea.
- **IDEA HOLD** — one or more named unresolved facts could reverse the idea decision.
- **DISQUALIFIED** — a confirmed implementation, rejection, misfit, collapse, confirmed duplication finding, or another named blocker removes the idea from the available pool.

Keep idea eligibility separate from lifecycle. An idea's eligibility disposition is **AVAILABLE**, **IDEA HOLD**, or **DISQUALIFIED**. Its lifecycle is **UNSELECTED**, **SELECTED**, **IN PROGRESS**, **APPROVED**, or **RETIRED**. Lifecycle changes do not erase the eligibility evidence or its history.

Return only repository and idea analysis. Maintain `Stage 00 Record.md` and `Ideas Pool.md`; create no problem artifact in this stage.

## Starting point

Use the material already supplied:

- **No repository supplied:** find and compare eligible repositories.
- **Repository supplied:** validate and use it; do not replace an eligible supplied repository unless asked.
- **Repository and commit supplied:** if the commit belongs to an already-started problem, preserve that problem unchanged. A fresh Stage 00 run still refreshes repository analysis to the latest canonical default-branch head and does not repin the existing problem.
- **Idea supplied:** validate it before inventing alternatives. Generate replacements only when the assignment permits them.
- **Existing eligibility record supplied:** retain supported findings, refresh facts that can change, and continue from the unresolved point.

A supplied repository, commit, or idea never bypasses a hard gate. Do not silently replace one that fails.

Keep one reusable repository-analysis directory for each repository (`workspace/repos/<owner>__<repo>/`, with the clone in `checkout/`). It contains one clean full-history checkout, `Stage 00 Record.md`, and `Ideas Pool.md`. Do not create an isolated problem directory or any problem artifact. Use temporary directories only for disposable probes and comparisons. A temporary tree must never become an unrecorded source of truth.

Inspect the repository and GitHub evidence directly. Use the GitHub CLI, APIs, local history, code inspection, or other research methods that fit the situation, then read the underlying material and make the judgment.

Stage 00 is repository and idea analysis only. Do not create public problem fields or any retained implementation, verification, packaging, or environment artifact. The only execution permitted for idea validation is the smallest repository-native control and disposable failing probe required below. Deeply inspect likely implementation areas, semantic interactions, preservation burdens, and incomplete approaches only to judge the quality and difficulty of an idea.

Every **AVAILABLE** idea must have one smallest useful disposable repository-native probe at the refreshed head. The probe must exercise a public or repository-authoritative path and fail specifically because the proposed behavior is absent or incorrect, not because of missing dependencies, network access, a broken environment, or unrelated baseline failure. Run at least one nearest existing control, sibling path, or minimal baseline invocation through the same local toolchain and entry point; the control must complete successfully. Bound any probe that may hang. A timeout counts as the feature-specific failure only when the missing or incorrect behavior being demonstrated is the hang; the control must still complete normally. Run the probe in a disposable tree, record the commands, intended observation, passing control result, and feature-specific failure in the analysis, and remove the probe and its tree completely. It is absence evidence only and must not become a retained test, contract, or problem artifact.

## Fast path

Work in this order:

1. Resolve the supplied starting point and read the existing `Ideas Pool.md` when present.
2. Resolve the canonical repository and refresh the analysis checkout to the latest default-branch head.
3. Clear the hard repository gates.
4. Understand the project’s purpose, ownership, maintained scope, and semantic architecture.
5. Validate the supplied idea or generate a compact slate of genuinely different candidates.
6. Remove obvious misses immediately: existing behavior, an implementing pull request, explicit maintainer rejection, poor fit, a previously recorded disqualification, or merely mechanical work.
7. Deepen every serious survivor through its governing semantics, necessary repository interactions, preservation burden, collapse risk, and hard-but-fair difficulty forecast.
7a. Write its family table (5–8 families, ≤ 10 requirements) and its **length forecast** (`reference/long-horizon-300k.md` §3: layers reworked, reading load, modes, **both collapse probes** (reuse shim and simplest independent design), language weight → LONG ≥ 330K / EDGE / SHORT). Disqualify SHORT. Write the single purpose sentence and check every family is needed by it (no bundling).
8. Run and remove one smallest feature-specific failing probe for every idea proposed as **AVAILABLE**.
9. Rank all available ideas qualitatively, update every candidate disposition in `Ideas Pool.md`, and preserve earlier history.
10. Refresh the default-branch head once immediately before finishing; when it moved, update the analysis, repeat every affected absence and clearance check, and rerun the control and failing probe for every idea that will remain **AVAILABLE**.
11. Return the refreshed Stage 00 analysis and stop.

Do not keep researching a confirmed disqualification. Do not repeat unchanged immutable research; reopen a conclusion only when the repository, assignment, current head, mutable upstream evidence, or a later recorded decision changes.

---

# 1. Clear the repository

Every hard gate must pass:

Read the current official contributor Guide and live Submission Criteria before applying a copied threshold or list. The Guide governs fixed repository and workflow rules; live criteria govern current displayed values and limits. An explicit newer official rule controls a conflict, but silence or omission does not remove a fixed gate. Approved examples and historical metrics are calibration only.

| Gate | Required result |
|---|---|
| Hosting | Public GitHub repository available through an ordinary public checkout. |
| Activity | At least one commit in the last 12 months, with no stronger evidence that the project is inactive, abandoned, or archived. |
| Popularity | At least 500 stars. |
| Maturity | Real production-level code, not a toy, tutorial, fixture, generated example, or benchmark shell. |
| Language | The platform/GitHub-reported repository language is TypeScript, JavaScript, Python, Go, Rust, C++, or Java; the selected task also has a real repository-native build and test path. |
| Licence | Governing licence resolves to an accepted SPDX identifier below. |

Fork status is not an eligibility gate. Return **REJECT** when the governing licence is absent or conclusively unlisted. Use **HOLD** only when conflicting or incomplete evidence leaves the governing identifier genuinely unresolved.

## Accepted SPDX identifiers

- MIT: MIT
- Boost: BSL-1.0
- Apache: Apache-2.0, Apache-2.0-Modified, Apache-with-LLVM-Exception, Apache-with-Runtime-Exception
- Creative Commons: CC-BY-1.0, CC-BY-2.0, CC-BY-2.5, CC-BY-3.0, CC-BY-4.0
- Other: BLAS, GNU-All-permissive-Copying-License
- BSD: BSD-1-Clause, BSD-2-Clause, BSD-2-Clause-Flex, BSD-2-Clause-FreeBSD, BSD-2-Clause-Modification, BSD-2-Clause-Patent, BSD-2-Clause-Views, BSD-3-Clause, BSD-3-Clause-Attribution, BSD-3-Clause-EricHeitz, BSD-3-Clause-HealthLevelSeven, BSD-3-Clause-LBNL, BSD-3-Clause-Modification, BSD-3-Clause-OpenMPI, BSD-3-Clause-plus-CMU-Attribution, BSD-3-Clause-plus-Paul-Mackerras-Attribution, BSD-3-Clause-plus-Tommi-Komulainen-Attribution, BSD-4-Clause, BSD-4-Clause-Argonne, BSD-4-Clause-Atmel, BSD-4-Clause-Giffin, BSD-4-Clause-PC-SC-Lite, BSD-4-Clause-Plus-Modification-Notice, BSD-4-Clause-UC, BSD-4-Clause-Visigoth, BSD-4-Clause-Vocal, BSD-4-Clause-Wasabi, BSD-4.3TAHOE, BSD-5-Clause, BSD-FatFs, BSD-Mixed-2-Clause-And-3-Clause, BSD-Protection, BSD-Source-Code

BSL-1.0 is the Boost Software License, not the Business Source License. Copyleft, share-alike, SSPL, Business Source License variants, compound identifiers, and unlisted identifiers do not qualify as written.

Judge maturity from maintained user-facing behavior, meaningful architecture, releases, users or dependents, established conventions, and active ownership. These are evidence, not extra numerical gates.

Record the source and observation date for mutable repository facts. GitHub API rate limiting or another failed metadata route is an evidence-access problem, not a repository failure; use ordinary public Git refs, checkout history, repository pages, or another primary route before returning **HOLD**.

---

# 2. Understand the project

Learn enough to state plainly:

- what the project exists to do and who relies on it;
- which behavior, representation, engine, state owner, or algorithm is authoritative;
- how public behavior reaches that authority;
- which extension, compatibility, and error conventions the repository follows;
- which areas are active, limited, deprecated, generated, or intentionally out of scope; and
- what a normal maintainer-quality contribution looks like here.

Use maintained documentation, code, examples, contribution guidance, history, issues, pull requests, Discussions, reviews, releases, and maintainer comments as relevant. Never infer a feature from a repository name, issue title, TODO, or directory name alone.

Repository fit is mandatory. The idea must serve a real project or user workflow and belong to behavior the repository owns. Positive maintainer endorsement is not required.

Reject an idea that depends on information or lifecycle authority the project deliberately discards, delegates, or places elsewhere. New state can still fit when the repository naturally owns that state and its lifecycle.

## Trace the semantic map

For a serious idea, identify only the repository seams that genuinely matter:

| Seam | Question |
|---|---|
| Public entry | What do users call, configure, parse, compile, store, or observe? |
| Representation | How is the relevant input constructed, normalized, identified, and owned? |
| Semantic authority | Which engine, planner, evaluator, validator, state machine, or store decides correctness? |
| Execution paths | Which real variants, targets, backends, adapters, or fallbacks share the promise? |
| State and lifecycle | What creation, mutation, ordering, concurrency, cancellation, expiry, or teardown matters? |
| Durability | What persistence, reopen, migration, compaction, recovery, or retention matters? |
| Compatibility | Which old behavior, data, public errors, standards, or round trips must remain stable? |
| Explanation | Does the project own diagnostics, provenance, witnesses, plans, history, or verification surfaces? |

When a maintained sibling capability exists, trace how it reaches the relevant public and semantic boundaries. When none exists, trace the governing abstraction and extension conventions directly. Absence of a sibling is neither a blocker nor evidence of fit.

Map only causal scope. The goal is one useful promise crossing the real boundaries it needs, not a manufactured subsystem count.

## Look for repository-specific opportunities

Strong ideas often close a real asymmetry:

- the project reads a representation but cannot preserve, write, recover, or validate it;
- it computes a result but cannot explain, prove, reproduce, optimize, or serialize it;
- it supports a semantic construct in one valid route, target, backend, or position but not equivalent ones;
- it handles the happy path but lacks atomicity, rollback, cancellation, restart, expiry, or recovery;
- it exposes current state but not history, provenance, retention, or verifiability;
- typed, raw, wire, stored, or round-trip forms disagree;
- parallel owners of the same abstraction disagree on ordering, identity, lifecycle, or errors;
- a coherent part of a standard or protocol is missing;
- an existing engine lacks a repository-fitting planner, scheduler, incremental analysis, or safe cache lifecycle.

An asymmetry is only a lead. Confirm that closing it is useful, maintained, fresh, and aligned.

Do not privilege a broad feature request over a deep repair. A reproducible defect in repository-owned semantics, state, ordering, concurrency, persistence, recovery, compatibility, or exact representation can be the strongest idea when its complete repair has meaningful coupled depth.

---

# 3. Discover or validate ideas

Ideas may come from open or closed issues, Discussions, roadmaps, TODOs, unresolved limitations, standards, user workflows, or fresh invention. An issue URL is optional. A small sketch or design proposal in an issue is not automatically disqualifying, but a complete publicly usable implementation or solution of the essential core is prior implementation and possible solution leakage and must be treated as a blocker.

For a supplied idea, trace its relevant path and validate it. When discovery is in scope, build a compact slate of semantically different candidates. There is no required candidate count. Only candidates that receive the serious analysis below enter the permanent pool; transient brainstorms do not.

For each serious candidate:

1. State the missing user outcome in one sentence.
2. Identify the governing invariant or tightly coupled semantic model.
3. Locate the repository authorities that own the outcome.
4. Follow the outcome through every public, representational, lifecycle, durable, and compatibility boundary that is genuinely necessary.
5. Remove any surface that does not serve the same promise.
6. Identify the hardest coupled decisions and the plausible incomplete implementations that could miss them.
7. Ask whether the whole idea collapses into registration, renaming, repetitive transcription, copying a sibling, or exposing behavior already available elsewhere.
8. Define what users can observe and which outcomes are equivalent.
9. Name the correctness oracle: a repository-owned invariant, external language or standard, trusted reference implementation, exact serialized form, mathematical property, cross-backend equivalence, or deterministic public state transition.
10. Confirm that the missing outcome can be exercised deterministically through a repository-native path without private infrastructure or a live external service.

Reject or deprioritize a candidate whose complete value is merely mechanical. Reuse is legitimate; it becomes a weakness only when no meaningful repository-owned semantics or interactions remain.

Useful semantic depth can come from state, ordering, identity, lifetime, rollback, recovery, persistence, concurrency, compatibility, exact optimization, or cross-representation agreement. Breadth alone is not depth. Several unrelated functions do not become one coherent idea because they share a theme.

Apply a necessity check: if removing a proposed responsibility would not break the same user promise, governing semantics, or compatibility guarantee, it is probably a separate feature or padding.

Treat an idea as risky when it becomes fair only after inventing many author-chosen policies. Prefer an outcome whose essential correctness follows naturally from a maintained standard, reference behavior, repository invariant, or existing public convention.

The strongest recurring shape is:

> one coherent user outcome → repository-owned semantic authority → every causally necessary interaction → a specific preservation guarantee

This is guidance, not an architecture mandate. A coherent capability may have more than one substantial semantic authority when they share the same model and user outcome.

## Forecast hard-but-fair difficulty

Stage 00 forecasts difficulty qualitatively from repository evidence. Select ideas with substantial coupled semantics and integration, credible incomplete-implementation families, and a coherent complete path. Do not predict an exact pass rate, run count, message count, file count, or implementation size.

Before marking an idea **AVAILABLE**, make an evidence-based qualitative judgment that it satisfies every current idea-level criterion that can be decided through repository analysis, including originality, repository fit, coherent scope, depth, public observability, and constructibility. Treat a required criterion as a gate, never as permission to add padding, separable behavior, or artifacts this stage does not own.

Approved problems and historical outcomes are directional calibration only. Never impose a particular line count, file count, subsystem count, ratio, algorithm, patch shape, or review score to manufacture difficulty. Generated, copied, repetitive, formatting-only, fixture, test, vendored, build, or unrelated changes are not qualitative evidence of depth. A compact implementation can be deep; a large direct implementation can be easy.

Before marking a candidate **AVAILABLE**, deeply inspect the repository-native implementation space only far enough to establish that a coherent complete implementation exists, maximum legitimate reuse does not collapse the idea, and the hard parts are real. Keep this as private idea-analysis evidence rather than drafting any problem artifact. Examine:

- **Semantic core:** which independently missable correctness decisions remain after reuse?
- **Causal authorities:** which repository-owned representations, engines, state owners, lifecycle paths, or compatibility surfaces must agree?
- **Interaction burden:** where must those authorities exchange or preserve meaning rather than merely forward data?
- **Preservation burden:** what old behavior, state, ordering, identity, errors, durability, or round trips must remain correct?
- **Incomplete-solution families:** which substantial near-solutions could handle the headline path while still being observably wrong?
- **Shortcut resistance:** could a stub, hard-coded answer, fixture special case, or one-route shortcut appear complete without implementing the governing semantics and their necessary interactions?
- **Discoverability:** is every necessary semantic rule naturally expressible or derivable from the repository and its conventions, without hidden author preferences?
- **Observability:** can the important distinctions be verified through deterministic repository-owned behavior?
- **Natural footprint:** which concrete files or areas are causally implicated, and why would removing any of them break the same promise?
- **Collapse risk:** does an existing helper, sibling, generated path, or local branch already perform the hard part?
- **Construction feasibility:** can the complete behavior be implemented and verified without hidden infrastructure, inaccessible facts, or artificial scope?

A strong forecast has several coupled, independently missable decisions. A substantial near-solution can look correct on the common path yet fail for fair, discoverable reasons involving state, ordering, lifecycle, representation, compatibility, recovery, or another governing invariant. The necessary changes arise from one user outcome and require sustained repository understanding.

For each serious idea, build a transient near-solution matrix. For every independently missable decision, name the most natural incomplete implementation, the observable state in which it diverges, and whether that distinction is fixed by the repository or is merely an author preference. Extend the matrix only along distinctions the current repository makes causal—such as lifecycle timing, representation or version boundaries, nested versus parent authority, scoped versus broad truth, or local versus global identity. For every extension, cite the repository path and public outcome that makes it applicable. Do not inherit a failure family or expected result from another task without that causal match. Historical patterns may suggest questions, never answers. This matrix is idea-analysis evidence, not a hidden-test plan and not permission to prescribe an implementation.

Use these non-exhaustive diagnostic families only after that causal link is established.

For stateful, asynchronous, concurrent, reactive, or multi-adapter work, distinguish synchronous from deferred publication, render-to-effect gaps, callback re-entry, cancellation, teardown, and any adapter timing that can change the public result; group variants only when current source proves the relevant semantics equivalent.

For persisted or wire data, separate semantic provenance from physical layout, trace version-selected decoding and rewrite behavior, and require authentic historical layouts with multiple distinguishable values instead of relabelled current data.

For compound semantics, distinguish final public truth from prefilters, candidate generators, partial caches, and display projections, and treat parent and nested authorities independently unless the code proves one shared owner.

When truth, complement, selection, or provenance is local to each object, compare different nonempty local domains and a correct empty local result so a repository-wide or first-object shortcut cannot hide behind later output clamping.

These patterns help discover repository-specific near-solutions; they do not add scope or settle an outcome by themselves.

Use that matrix to forecast semantic depth, construction feasibility, and deterministic observability. The idea should admit a coherent complete design, while several repository-plausible shortcuts remain observably wrong. If the only way to distinguish a shortcut is a hidden author preference, mark the idea **IDEA HOLD** or **DISQUALIFIED** rather than inventing a rule during Stage 00.

A weak forecast collapses into registration, forwarding, renaming, repetitive transcription, copying a sibling, exposing existing behavior, or adding many disconnected cases. It is also weak when apparent difficulty comes from ambiguous requirements, unavailable information, one obscure trick, environment trouble, flaky behavior, boilerplate, generated output, or a plan to attach separable requirements later.

Do not advance a thin seed on the assumption that work outside this analysis can expand it into a harder task. Choose a stronger candidate now, or recognize every causally necessary route, lifecycle, compatibility rule, and preservation guarantee of the complete user outcome during the idea analysis. Do not add independent features merely to increase size.

When a candidate's difficulty reserve is doubtful, prefer a stronger cleared candidate. Use **IDEA HOLD** only for concrete unresolved facts, not to preserve a weak idea for later hardening.

The central question is:

> Does this one coherent outcome naturally require enough independently missable semantic and integration decisions that a substantial near-solution can still be wrong for fair, discoverable reasons?

## Compare finalists

Compare candidates without a formula:

1. Repository fit and user value.
2. Freshness and maintainer alignment.
3. Depth of the governing semantics.
4. Necessary interaction among real repository-owned behaviors.
5. Resistance to mechanical collapse or existing substitutes.
6. Objective public observability and fair treatment of equivalent outcomes.
7. Difficulty after maximum repository-native reuse, including credible incomplete-solution families.
8. Natural implementation pressure, preservation burden, and resistance to a deceptively narrow solution.
9. Feasibility of implementing and verifying the complete scope through repository-owned behavior.
10. Upstream-collision risk and consistency with the existing idea pool.

Select and rank the complete coherent scope of every serious surviving user outcome. Remove padding and separable features, but do not trim causally necessary routes, lifecycle behavior, compatibility rules, or preservation guarantees merely to make an idea smaller. Do not select a thin seed that depends on later expansion. Retain every genuinely cleared idea in the available pool; retain disqualified and held ideas in their historical sections with concise reasons.

An **AVAILABLE** idea is one for which repository eligibility, every current analysis-level idea criterion, absence, prior implementation, maintainer alignment, causal depth, deterministic observability, and the disposable failing probe were actually checked at the recorded head. Do not label a partially researched candidate available; give it an honest unresolved disposition instead.

---

# 4. Clear each serious idea

## Freshness and prior implementation

The requested behavior must be absent at the refreshed canonical default-branch head. Do not make an absent behavior appear fresh by analyzing an older commit.

Research the concept by purpose, symptom, semantics, mechanism, synonyms, and plausible alternate wording. Inspect current code and relevant history together with open, draft, merged, closed, and abandoned pull requests; open and closed issues; Discussions; reviews; design records; releases; and substantive maintainer comments.

Resolve repository redirects and renames to the canonical upstream. Read titles, bodies, review threads, comments, and linked material rather than search snippets alone.

Existing neighboring or partial behavior does not block a genuinely fresh extension. Remove that overlap mentally and confirm that a useful independent core remains.

Any pull request that substantively implements the idea’s essential behavior blocks it, regardless of status, outcome, or whether it landed. A pull request that only mentions the idea does not block it.

For partial or adjacent work:

- identify the indispensable semantic core;
- decide whether the prior work already implements it;
- ask whether the candidate mainly finishes, exposes, renames, or repackages it;
- remove the overlap and inspect what remains; and
- confirm both changes could reasonably coexist.

Mark the idea **DISQUALIFIED** when prior work substantially solves it. Rescope only around a genuinely independent core. Use **IDEA HOLD** when substantive overlap remains ambiguous.

## Maintainer alignment

Only explicit substantive rejection by an actual maintainer or governing decision-maker blocks the idea. The decision must reject the requested capability or establish a repository-scope rule that necessarily excludes it.

Verify the speaker’s role and read the decision in context. Record the direct link, exact quote, role, and date. Do not infer rejection from a label, closure, participant comment, adjacent feature, broad concern, or rejection of a different mechanism.

A clear ruling that the capability belongs in another layer, or that the necessary public surface is deliberately frozen or excluded, is a blocker.

Silence, no issue, no reply, closure without rejection, a discussion without an implementation, general reluctance, or rejection of another mechanism does not block the idea. No affirmative approval is required.

## Idea-pool history and status changes

Read the repository's existing `Ideas Pool.md` before adding or ranking ideas. Do not create a second entry for the same outcome. Refresh **Available**, **Hold**, and newly proposed ideas against the latest head. Refresh a historical completed, disqualified, abandoned, superseded, or permanently retired entry only when concrete new evidence could change its recorded status. When upstream has since implemented or rejected a current idea, move it out of the available section and record the new evidence.

`Ideas Pool.md` preserves every status transition. When new evidence changes an idea's status, move the entry to the matching section and append the date, concrete reason, and evidence. Never delete or overwrite its earlier status, ranking, reason, or evidence history.

---

# 5. Refresh the analysis head and decide

Every fresh Stage 00 run uses the latest publicly reachable full commit SHA at the canonical default-branch head observed on that run's completion date. Never choose an older stable commit merely because it is convenient, already cached, previously analyzed, or easier to test. Resolve redirects and mirrors to the maintained project home; when the selected repository is a fork with independent production ownership, record its relationship to any upstream.

Fetch and resolve the default branch at the start. Immediately before finishing, query it again. If the head moved, update the clean analysis checkout and repeat every code inspection, absence check, and upstream comparison whose result could have changed. Rerun the control and disposable failing probe for every idea that will remain **AVAILABLE**, even when the diff appears unrelated, so its probe evidence always names the exact recorded analysis SHA. The record's analysis SHA is the latest head actually verified at completion, with its observation time.

Do not alter the base commit of an already-created problem unless the user explicitly starts it over. A new Stage 00 run for the same repository updates only repository analysis and the idea pool.

Before deciding, reconfirm at the refreshed head:

- the requested behavior is absent;
- no pull request in any state implements its core;
- no applicable explicit maintainer rejection exists;
- for every idea marked **AVAILABLE**, its control passes and its disposable feature probe fails for the intended reason at the refreshed head; and
- every pool entry has an honest current disposition.

Revalidate mutable evidence before relying on an older decision. Immutable source and history evidence may be reused when the governing SHA and claim are unchanged.

When independent local review is available, freeze the analysis and ask one read-only auditor to challenge the refreshed head, upstream clearance, repository fit, coherent idea boundary, oracle, failing probe, difficulty-collapse risk, and pool dispositions. This is a read-only authoring audit. The auditor must not edit the shared workspace, create problem artifacts, or replace the primary research. Reconcile every concrete finding against current evidence before the decision.

| Disposition | Use it when |
|---|---|
| **REJECT** | A hard repository gate fails. |
| **HOLD** | A concrete unresolved fact could reverse repository eligibility. Name the fact, competing outcomes, and evidence needed. |
| **ELIGIBLE** | Every repository gate passes at the refreshed head. |
| **DISQUALIFIED** | The idea exists, has an implementing pull request, was explicitly rejected, is repository-misaligned, is later shown to duplicate prior work, collapses into mechanical or already available work, cannot be objectively observed, or cannot become challenging without padding or separable scope. |
| **IDEA HOLD** | A concrete unresolved fact could reverse the idea decision. Name it and the evidence needed. |
| **AVAILABLE** | At the refreshed head, the idea is absent, upstream-cleared, repository-fitting, probe-confirmed, objectively observable, coherently deep, constructible without hidden infrastructure, has ≤ 10 requirements in 5–8 families, and has a LONG (or gated EDGE) length verdict. |

---

# 6. Required analysis files

Stage 00 maintains exactly two author-only analysis files and no problem artifacts.

## `Stage 00 Record.md`

Refresh this file for the current run:

1. **Repository decision:** disposition and one-sentence reason.
2. **Repository:** canonical public URL; dated evidence for stars, recent activity, archive and maintenance status, production maturity, platform/GitHub-reported language, native build/test ecosystem, exact SPDX licence, and any fork relationship.
3. **Analysis head:** default branch, latest observed full SHA, public reachability, observation time, and confirmation that the clean analysis checkout matches it.
4. **Project map:** purpose, users, maintained scope, semantic authorities, public paths, extension conventions, and every repository seam materially relevant to the serious ideas.
5. **Repository opportunities:** the deep asymmetries, defects, missing semantics, standards gaps, lifecycle weaknesses, or representation disagreements discovered during this run.
6. **Idea analyses:** for every serious idea, record its user outcome, repository ownership, governing semantics, necessary interactions, preservation burden, closest reuse and prior work, near-solution matrix, collapse risk, construction feasibility, deterministic oracle, upstream clearance, applicable current idea-level criteria, **family table (≤ 10 requirements)**, **length forecast and verdict**, and current disposition. For an **AVAILABLE** idea, also record the disposable control and probe commands, passing control result, and feature-specific failure. For another disposition, record the earlier blocker and state that no probe was required when the idea was eliminated before probing.
7. **Ranking:** order all **AVAILABLE** ideas from strongest to weakest with concise comparative reasons. There is no required number of ideas; one run may add one, two, three, or more when the repository supports them.
8. **Open facts:** every repository or idea hold and the exact evidence needed. Omit when none.
9. **Run changes:** what was added, refreshed, re-ranked, moved, or disqualified relative to the prior record and pool.

## `Ideas Pool.md`

Maintain this file cumulatively. Only serious analyzed candidates enter it. Never delete an idea or erase its history. Keep these ordered sections:

1. **Available:** current ranked ideas eligible for selection.
2. **Selected or in progress:** ideas with an active problem and its saved base SHA.
3. **Hold:** unresolved ideas and the evidence needed.
4. **Approved:** ideas whose recorded lifecycle is approved.
5. **Disqualified or retired:** ideas blocked by upstream implementation or rejection, confirmed duplication, repository misfit, mechanical collapse, supersession, or another recorded reason.

Each pool entry contains a stable short name, current eligibility disposition, current lifecycle state, first-seen date, last-reviewed date, latest verified analysis SHA, one-sentence outcome, primary semantic depth, family count and requirement count, length verdict, upstream-clearance summary, reason for its ranking or removal, and a dated append-only status history with direct evidence. An **AVAILABLE** entry also records its passing control and failing-probe result; another disposition records the earlier blocker and why no probe was required when applicable. Move the current entry between sections when status changes while appending the transition; do not erase or silently rewrite its history. If accidental duplicate entries are found, merge them into one canonical entry and append a dated merge note preserving the former names and evidence.

Do not create or update any problem artifact in Stage 00.

When the user selects an **AVAILABLE** idea during this analysis, confirm that its latest verified analysis SHA is still the canonical default-branch head; otherwise refresh the analysis first. Update only the entry's lifecycle to **SELECTED** and record the exact verified SHA. Create no directory, clone, `Base Commit.txt`, or other problem artifact.

Unsupported conclusions are not passes. Complete the research needed for an idea or give it **IDEA HOLD**; never place it in **AVAILABLE** merely because it sounds promising.
