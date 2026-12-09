# Stage 03 — Solution

> **Olympus update (Nov 2026) — read first.** Skill: `skills/olympus-solution/SKILL.md`.
>
> - Official S1–S4: meets every requirement, no regressions / follows existing patterns, no irrelevant changes,
>   **no AI-generated artifacts** (narrating comments, unexplained defensive code, new patterns).
> - **Avoid editing pre-existing test files** in the solution: verifySolution fails with `base_tests_in_solution_files` when `base` runs a test the solution changed. Only mechanically forced maintenance (snapshot regeneration, compile fix) is allowed, and that file must stay out of `base`.
> - Solution Quality runs the reference on realistic inputs for every behaviour the prompt, the repo and common
>   engineering standards require, crossing each named behaviour with each named mode, without seeing your tests.
>   Run that cross-product yourself first (and seeded random histories for stateful stores).
> - Cheap convention wins that reviewers ask for: CHANGELOG entry, docs for new on-disk/public state, formatter on your
>   lines only, reuse shared helpers, no obsolete helpers, no allocation in hot paths.
> - No LOC floor and LOC is not priced. Never pad. Approved references: +770..+5,364 lines, 8–115 files.
> - **Dec 2026:** match every field and moment of a mirrored bookkeeping path (flush, finish update, close, rebuild);
>   run the SQ mock before the paid check; after SQ passes, leave non-blocking notes alone.


## Mission

Turn one provided public task contract at one exact repository commit into a complete, maintainer-quality production implementation.

Own only:

- production source and configuration needed to implement the behavior;
- necessary public exports, registrations, manifests, and build integration;
- committed generated outputs produced from their repository-owned source; and
- public documentation that the repository normally requires with the changed surface.

Return the completed solution-owned files and the evidence produced by this work. Make no changes outside this ownership; use the bounded earlier-artifact repair rule below when an input is defective, and otherwise report an ownership conflict instead of rewriting another owner's work.

Do not add or alter task-specific validation or any validation-only expectation, snapshot, golden, fixture, fake, registration, or runner selection here, except for the smallest baseline-maintenance edit mechanically forced by the contracted production change: normally a committed output regenerated from an unchanged pre-existing input by the repository's normal workflow, or a compile-compatibility update to an existing call, mock, or literal after a required public interface or type change. Preserve the existing path or identity and every unrelated assertion, and add no independent case or assertion. Anything broader is an ownership conflict. A pre-existing validation whose expected public outcome the new contract directly supersedes is test-owned: Stage 02 may modify, replace, or remove it under its audited contract-superseded-validation rule. Never delete, weaken, skip, or rename existing repository validation merely to accommodate an incorrect implementation.

Freeze the solution-owned path inventory before returning it, including every created, modified, deleted, or renamed path and both sides of each rename. Prefer a path set disjoint from the frozen test-owned inventory. A shared textual path is allowed only when maintained repository layout makes it unavoidable, the test-owned and solution-owned regions are exact and non-overlapping, neither owner changes its mode or type, each owner projection is independently reconstructable from the saved pin, and applying the test-owned projection before the solution-owned projection produces the exact intended combination. Reverse order remains required for disjoint paths and diagnostic for an approved shared path. Binary content, overlapping changed bytes, inseparable semantics, or an ambiguous projection remains an ownership conflict.

Except for an authorized bounded repair to an earlier artifact under the rule below, create no retained artifact outside the solution-owned repository files and the returned solution record. Temporary probes, clean-tree checks, and authoring notes must be disposable.

## Starting point

Begin with:

- the repository at the full commit recorded in `Base Commit.txt`;
- the final public task contract;
- the complete frozen Stage-02 test-owned files, modes, path inventory, and aggregate content-and-mode identity;
- the Stage-02 authored identity inventory, canonical harness commands, pristine evidence, and execution requirements;
- the repository's normal build and validation capabilities;
- any supplied implementation draft.

Verify before editing that the checkout is exactly the full commit in `Base Commit.txt` and that the supplied Stage-02 state matches its frozen identity. Treat that saved pin, the public contract, and the frozen test-owned state and inventory as authoritative inputs for repository state and ownership. Treat the tests and supplied validation results as revision-bound behavioral evidence, not authority for an unstated requirement. Do not change an earlier artifact merely because another contract or implementation would be easier.

Read the current official contributor Guide and live Submission Criteria before applying copied solution-artifact or validation rules. The Guide governs fixed solution-artifact rules; live criteria govern current assignment-specific values and limits. Only an explicit newer official rule supersedes a fixed rule copied here.

Implementation work may expose a concrete defect in earlier work. When it does, pause solution work and repair only the affected earlier artifact under its own standards:

- correct Stage 00 when current repository evidence disproves eligibility, absence, ownership, constructibility, or objective observability;
- correct Stage 01 when the public contract is ambiguous, contradictory, repository-incompatible, or missing an indispensable nondiscoverable outcome;
- correct Stage 02 when a test is unfair, incomplete for a distinct public promise, non-behavioral, or ownership-conflicting.

State the exact evidence for the repair, preserve every still-valid earlier decision, refreeze the affected input, and repeat only the checks invalidated by that repair. Never expand the contract to justify a desired test or implementation, weaken validation to make incomplete code pass, or move test-owned behavior into production. If a repair would replace the selected outcome or materially broaden its scope, stop and report the contradiction instead. If a necessary solution change reaches a test-owned path, use the narrow shared-text exception above only when its independent ownership proof is satisfied; otherwise repair the ownership classification under Stage 02 or report the conflict. Never alter either owner silently.

When existing implementation work is supplied, preserve every correct and necessary part. Replace only behavior or structure that is incomplete, incorrect, unsafe, duplicated, irrelevant, or inconsistent with the repository.

If a required repository capability cannot be exercised, name the exact missing capability and the evidence that remains unproved. Never infer a clean result from an unavailable or internally contradictory run.

## Core standard

The solution is complete only when all of these are true:

- Every observable choice fixed by the public contract, a named compatible authority, or one clear maintained repository convention is implemented completely.
- Every applicable public route and shipped form reaches the behavior through the appropriate repository semantic authority.
- Existing supported behavior remains unchanged except where the public contract expressly changes it.
- The implementation follows the repository's architecture, abstractions, naming, error handling, formatting, documentation, and file organization.
- Every added observable behavior has a basis in the public contract, a named compatible authority, or one clear maintained repository convention.
- No unlicensed public symbol, output field, validation rule, side effect, or behavior is introduced; existing compatibility and safety invariants still apply to every new route they govern.
- No irrelevant edit, speculative hardening, opportunistic refactor, dead code, duplicated semantic path, or fixture-aware shortcut remains.
- Every correctness, determinism, atomicity, lifecycle, compatibility, performance, or security hazard introduced by the change, or directly governing its new production paths, has been resolved without unrelated hardening.
- Repository-native formatting, static analysis, compilation, regression validation, and task-specific behavioral validation are clean, subject only to the evidenced unrelated exclusions allowed by Section 9.
- Every concrete defect found during implementation or the frozen review is fixed or closed with current evidence.

A green validation result proves only that the exercised behavior passed. It does not by itself prove contract completeness, integration completeness, or production quality.

If an incomplete implementation passes the available validation, complete the implementation anyway. Repair a demonstrated Stage-02 coverage gap under the bounded earlier-artifact rule; do not narrow the contract to the exercised subset or add speculative cases without a credible survivor.

The public contract fixes observable behavior. For details it deliberately leaves open, choose the simplest complete form supported by the closest maintained repository convention. Validation is evidence of behavior, not authority for a private implementation shape.

## Fast path

Work in this order:

1. Reconstruct each distinct public promise and preservation guarantee.
2. Learn the owning architecture and the closest maintained analogue, when one exists.
3. Build a private requirement-to-code and integration-ripple ledger.
4. Establish one source of truth for each semantic decision and a repository-native data and state model.
5. Implement the governing invariant before its adapters and presentation layers.
6. Wire every applicable route, representation, lifecycle transition, and shipped form through those authorities.
7. Resolve conditional correctness, compatibility, error, security, and performance hazards.
8. Remove scope drift, duplicate logic, dead state, warning debt, and non-native code shapes.
9. Run the smallest meaningful repository-native validation surface that covers the evidenced blast radius and the Stage-02 behavior.
10. Freeze the complete implementation and review it once through contract, ripple, adversarial, and maintainer lenses.
11. Resolve every substantiated implementation finding in one coherent batch.
12. Rerun the affected validation once and return the solution record.

Choose the simplest complete maintainer-quality implementation that naturally belongs in this repository.

---

# 1. Reconstruct the executable contract

Read the complete public contract before editing. Separate its distinct observable promises, exceptions, defaults, preservation clauses, and accepted equivalences into implementation obligations. Do not turn every grammatical conjunction or plural into a separate obligation when it does not change production behavior.

Build a private ledger with one row for each distinct obligation:

| Field | Question |
|---|---|
| Public promise | What exactly must a user be able to observe? |
| Basis | Is the behavior stated publicly, fixed by a named compatible authority, or fixed by one maintained repository convention? |
| Public interface | Which details are expressly promised or necessarily fixed by a maintained repository convention? Which compatible choices remain open? |
| Public routes | Through which calls, commands, formats, adapters, targets, bindings, or lifecycle paths can it occur? |
| Semantic owner | Which repository component should decide the behavior? |
| Implementation | Which production branch, type, state transition, or helper fulfills it? |
| Negative or absence promise | What must not happen, be emitted, allocated, persisted, accepted, or changed? |
| Boundaries and failure | Which limits, invalid states, error outcomes, and unchanged-state guarantees apply? |
| Ripple | Which representations, registries, copies, persisted forms, or shipped variants must agree? |
| Preservation | What existing behavior must remain unchanged at the touched boundary? |
| Evidence | What current result proves the implementation, and what remains independently inspected? |

Freeze the applicable interface facts for each contracted public entry point before implementation. A nearby API is evidence of repository style, not permission to change an expressly promised shape. Stop only when unresolved ambiguity would materially change public behavior or fairness; choose ordinary internal forms through maintained repository convention rather than guessing what validation might expect.

Trace in both directions:

- Every public promise must reach concrete production behavior.
- Every added production behavior must trace back to a public promise or a necessary repository invariant.
- Every added behavior-bearing branch must be reachable by a real production path and supported by current validation or independent evidence. Record the basis and limitation of a necessary conservative guard that no safe repository-native capability can exercise; remove an unnecessary unexercised branch.

Treat `only`, `never`, `unchanged`, `no extra`, `optimal`, and `only when needed` as first-class obligations. A correct positive result does not prove an absence, exclusivity, minimality, or non-allocation promise; trace and prove both sides across every applicable route and execution phase.

Internal machinery may be more detailed than the public prose when the behavior genuinely requires it. That does not license an observable superset. Extra exports, fields, accepted inputs, rejection rules, side effects, diagnostics, or output are scope defects unless the repository already requires them.

If two reasonable interpretations would produce different public outcomes and the repository does not settle them, repair Stage 01 under the bounded earlier-artifact rule or stop and state both. Equivalent repository-native implementation choices are engineering freedom, not a contract ambiguity. Do not choose a public interpretation merely because it makes the current implementation easiest.

---

# 2. Find the real architecture before writing

Read the files that own the behavior, their consumers, and the closest maintained analogue when one exists; otherwise trace the governing abstraction directly. Follow the behavior from public entry to its final effect rather than inferring architecture from names or directories.

Establish:

- the semantic authority: parser, compiler phase, planner, evaluator, state machine, validator, store, serializer, registry, or other owner of truth;
- the current data carrier and its ownership, cardinality, scope, and lifetime;
- where validation and error translation belong;
- where state is created, copied, mutated, persisted, invalidated, recovered, and destroyed;
- which adapters, fallbacks, backends, targets, bindings, or formats reach the same promise;
- which of those routes publish state synchronously, defer it through rendering or effects, permit callback re-entry, or delay teardown;
- which files are generated, what authored source feeds them, and how freshness is maintained; and
- which repository-native validation defines a normal merge-ready change in this area.

Reuse an existing carrier when it already owns the same information with the same lifetime and cardinality. Create a parallel carrier only when reuse would conflate different ownership, scope, units, identity, or lifecycle.

Extend the repository's real semantic machinery. Do not replace a parser with token scanning, a typed model with string matching, a state owner with a side cache, or a maintained pipeline with a local duplicate merely because the shortcut satisfies one example.

Place shared admission, permission, capability, validation, or state-changing logic at the authoritative boundary that has the required context and is reached by every applicable route. Keep route-specific translation and diagnostics in their native adapters. A check placed above one public wrapper is incomplete when another wrapper, background path, recovery path, or internal transition can bypass it.

Enforce contracted structural validation before simplification, optimization, empty-data handling, estimate-only execution, delegation, or another early return can erase the invalid input. Apply the same rule at every public wrapper that can terminate before reaching the shared semantic authority. A late validator that works only on ordinary nonempty execution is an integration gap even when the main route is correct.

Treat an established semantic node—such as a specialized predicate, matcher, validator, planner, or repository equivalent—according to its final public semantics. An internal prefilter, candidate generator, index hint, approximate bound, or child used only to locate candidates is not necessarily equivalent to the node's authoritative result. When new code traverses existing semantic machinery, reuse that result or its maintained evaluation contract rather than promoting a broader implementation detail into public truth.

---

# 3. Choose one coherent implementation model

State the governing invariant privately before adding code. The feature should have one coherent reason that all of its pieces belong together.

Design so that:

- one component owns each semantic decision;
- adapters translate into and out of that component instead of reimplementing it;
- parallel public routes share the same semantic rule while retaining each route's established repository-native error identity, translation, and diagnostics unless the contract or repository requires one common form;
- state has an explicit owner, lifetime, identity, and cleanup rule;
- exact public names and result shapes are exposed only at their natural repository integration points; and
- compositions that the public contract or maintained repository behavior does not support are rejected at the normal validation boundary rather than half-working or falling back silently.

Keep public entry points thin when the repository does. Organize mutually dependent and distinct responsibilities according to maintained repository boundaries.

Add an abstraction only when it removes real duplication, expresses a domain invariant, or provides an integration seam the behavior needs. Do not create wrapper layers, pass-through helpers, nominal types, or new patterns solely to make the change appear substantial.

Every added symbol must be reached by a real production path or belong to the exact contracted public surface; otherwise remove it. Documentation does not justify an unlicensed export. Shrink accidental surface instead of expanding the public contract after the fact.

---

# 4. Work the integration ripple

Inspect only routes and conditional failure patterns that can affect a current public promise, preservation guarantee, or governing repository invariant. Historical examples are diagnostic patterns, not implied requirements. For every additional route or guard, name the current repository path and the observable contract, preservation, or invariant consequence that makes it necessary; otherwise omit it.

For every new value, variant, option, state, operation, protocol element, or output, locate its closest maintained analogue when one exists, then inspect the applicable seams:

| Seam | Inspect |
|---|---|
| Definition | Declaration, construction, parsing, normalization, and validation. |
| Semantics | Conversion, registration, selection, dispatch, fallback, and rejection. |
| Identity | Copy, clone, equality, hashing, caching, ownership, and destruction. |
| State | Storage, invalidation, migration, compaction, persistence, and recovery. |
| Representation | Encoding, decoding, serialization, rendering, and presentation. |
| Exposure | Public modules, packages, headers, commands, bindings, and alternate committed forms. |

Inspect a parallel route only when it reaches the same public promise or the change can affect one of its preserved repository invariants. Consider alternate adapters, targets, formats, execution modes, fallbacks, and persisted forms as prompts rather than a mandatory cross-product; omit any route without a causal link.

When a shared enum, tagged union, registry, table, or index space is widened, inspect every exhaustive branch, downcast, visitor, printer, serializer, and parallel index-aligned structure. Derive parallel data from one source of truth where the repository permits it.

When arrays, columns, registries, result sets, masks, or time axes share positions, preserve their cardinality, ordering, and index alignment. Distinguish a suppressed entry from a present entry whose value is absent.

Apply ordering, deduplication, precedence, and fallback at every independently sourced level that the contract covers. A parent collection and a nested, delegated, subresource, or alternate-owner collection may require the same visible rule while using different production paths; do not let a last-write map, incidental iteration order, or positional shortcut silently choose a different winner at one level. Pair related values by the stable public identity the contract names whenever their storage orders can differ.

When a public type participates in repository-maintained size, memory, cost, or footprint accounting, update that accounting for every newly owned value through the repository's established formula and units. Keep the calculation synchronized with copies, serialization, and optional presence, but do not invent a new externally visible accounting model.

When a context, scope, plan, or state type changes, inspect every constructor, copy, clone, cache, reset, and call site. Compilation proves that a value was supplied; it does not prove that each site supplied the correct value or preserved it across cloning and restart.

When the repository has a maintained generator, edit its authored input and regenerate the committed output. If the maintained convention requires reviewed manual reconciliation instead, follow that convention and prove source/output consistency. Never treat a hand edit to self-declared generated output as the source of truth, and never leave committed output stale after its source changes.

---

# 5. Implement exact semantics, not the exercised subset

Implement the general rule first, then confirm the applicable boundaries and interactions.

For each changed semantic authority, consider the most plausible complete-looking repository-native shortcut and the evidence that rules it out. Examine scope, identity, lifecycle, representation, absence, ordering, and interaction only where a shortcut could change the current public outcome; do not build a generic adversarial cross-product.

## Values and boundaries

Distinguish missing, null, false, zero, index zero, empty, default, and absent states wherever their public meanings differ. Handle exact equality boundaries as deliberately as values just inside and outside them.

Validate applicable duplicates, overlap, repeated identities, malformed shapes, mismatched dimensions, and empty domains. Pair rejection logic with the nearby accepted case so valid edge inputs are not rejected by an over-broad guard.

When the contract says every, all, exact, complete, optimal, minimum, or maximum, do not narrow it with an undisclosed subset, cap, heuristic, special case, or fallback. A resource guard is valid only when the public semantics or repository policy permits the resulting behavior.

## Evaluation and ordering

Preserve exact-once evaluation when inputs, receivers, callbacks, or targets may have side effects. For a multi-item operation, plan against the complete original state when pairwise mutation would change later decisions, alignment, or coordinates.

Keep precedence, short-circuiting, tie handling, stable ordering, and candidate arbitration consistent across routes. Selecting the first locally valid result is wrong when the promise requires a global choice.

Where evaluation uses short-circuiting, caches, complements, projections, wrappers, or several phases, preserve the same authoritative semantics across every applicable path. Treat unvisited state as unknown unless the repository defines otherwise, compute results against the correct public universe, and do not let an optimization or transparent wrapper erase independent selection, ranking, transformation, provenance, or result-shape behavior.

Make public results deterministic wherever the contract does not permit freedom. Do not expose iteration order, process identity, wall-clock timing, host locale, random seeds, or unstable storage order accidentally.

## Numeric and algorithmic behavior

Handle overflow, signedness, narrowing, precision, rounding direction, non-finite values, and zero-size domains according to the public model and repository conventions.

An optimization must preserve exceptional values, evaluation count, error timing, aliasing, and side effects. Skipping a mathematically neutral operation is invalid when machine arithmetic or user code can observe the difference.

Terminate recursion, graph traversal, and convergence from structural progress, explicit state, or a repository-defined refusal. Use the identity or equality model required by the contract and repository; never substitute semantic equality for identity or identity for semantic equality. Do not add an arbitrary depth or iteration limit that changes an exact promise.

Respect execution-phase constraints. Behavior that applies both locally and at package, module, global, or static initialization may require different repository-native representations while preserving the same public semantics.

## Text, formats, and identities

Respect Unicode, normalization, case rules, escaping, encoding units, and byte-versus-character offsets where they affect public behavior.

Parse through the repository's authoritative grammar or decoder. Validate outer framing before a tolerant inner decode. Preserve unknown or opaque material when the contract requires round-trip fidelity.

When one grammar is embedded inside another, recognize outer separators only where the embedded grammar permits them. Account for applicable escaping, quoting, character classes, nesting, empty forms, and adjacent tokens before consuming a delimiter; do not replace the maintained grammar with a flat split that handles common examples while corrupting valid embedded forms.

Composite identities, equality, and cache keys must include every behavior-affecting component and use a canonical, unambiguous representation. Internal hashed collections must retain complete equality keys. When a hash is itself a public identity or integrity value, follow the public contract, named authority, or maintained repository scheme; do not invent an incompatible stronger or weaker public scheme. Do not join caller-controlled components with an ambiguous delimiter or use raw user names as generated identifiers without the repository's encoding rules.

---

# 6. Make state and lifecycle behavior explicit

Where the feature owns state, define every lifecycle phase it can actually reach rather than only its steady-state happy path. Use these as conditional prompts, not mandatory states:

- creation and initialization;
- first use and repeated use;
- mutation and observation order;
- copy versus alias behavior;
- reset, invalidation, and eviction;
- close, cancellation, teardown, and idempotency;
- partial setup and reverse-order cleanup;
- retry and re-entry;
- persistence, reopen, restart, migration, and recovery; and
- corruption, truncation, missing state, and incompatible versions.

When failure must be atomic, validate and stage work before protected effects become visible, then use the repository's transaction boundary or equivalent staged commit. Where sound rollback exists, restore every protected mutable effect, including values, metadata, history, deletion state, files, and registrations. Delay irreversible callbacks or events until commit. Cleanup failure must not silently replace or erase the primary failure unless repository policy says it should.

Do not store logical identity only as a physical address when compaction, regeneration, restart, or relocation can change that address. Preserve ordering and age metadata across every reorganization that uses them for policy decisions.

Keep per-call state out of shared mutable defaults and global scratch storage. Emit each event, callback, or hook exactly once per logical change according to the contract and repository, distinguishing absence from a no-op only when their public behavior differs.

When changes cascade, propagate them transitively with cycle protection when the contract requires it. When a callback, visitor, or walker uses sentinel results, distinguish those sentinels according to the repository contract before applying generic truthiness or value handling.

When concurrency is part of the behavior, use one coherent repository-native synchronization model in which every read and write of shared state participates correctly; that model may combine mechanisms when the repository does so deliberately. Audit concurrent success, shared failure, invalidation, cancellation, close, callback timing, and ownership transfer. Do not add concurrency where the contract does not need it.

For asynchronous, reentrant, or multi-stage work, maintain one coherent authoritative lifecycle state from validation through completion. Recheck operation currency after callbacks, reconciliation, queued work, or publication that can invalidate it; retain cancellation authority until no outcome can escape teardown; and publish from the authoritative state rather than a lagging projection. Preserve distinct operation ownership, accepted results, visible state, caller intent, subtype, version, provenance, and options whenever their lifetimes or meanings differ.

Evaluate leases, permissions, quotas, fences, and version guards at the authoritative state owner on every mutating path. A local pre-check may optimize, but it cannot replace the authoritative decision.

---

# 7. Preserve compatibility, errors, and safety

## Compatibility

Preserve existing public signatures, defaults, input domain, side effects, error timing, compatibility with persisted data and readers, emitted representation, and observable ordering unless the public contract expressly changes them.

When a new capability is optional, keep the existing path unchanged when it is disabled. When the contract deliberately changes default behavior, implement that change directly rather than adding a compatibility shim that contradicts it.

Check old data, old configuration, existing aliases, ordinary unaffected operations, and representation round trips only where the change can affect them. Preservation must be demonstrated at the real boundary; it is not implied by leaving one entry point unchanged.

When new and legacy representations coexist, implement the contracted precedence at the first shared semantic boundary and preserve the explicit legacy-only fallback. Do not infer precedence from whichever value is nonempty, whichever decoder ran first, or an accidental agreement between fields. Keep paired names, values, revisions, locations, or other provenance coherent when the chosen source changes.

When an operation rewrites persisted data, keep the physical bytes, descriptive metadata, reader selection, and any separately maintained migration or stale state truthful and mutually compatible. Verify the distinction through public behavior rather than pinning an incidental private version value.

## Errors

Use the repository's error types, construction paths, wrapping, location reporting, and ownership conventions. Equivalent failure conditions should remain semantically consistent while preserving route-specific public error forms the repository already establishes; require one shared identity only when the contract or maintained repository behavior does. Share exact text only when it is contractual or repository-stable.

Reject unsupported combinations explicitly at the normal validation point. Do not convert a permanent rejection into a retryable failure, silently return a default or empty result, or swallow an error inside a soundness decision. Never treat corruption as valid: recover it, isolate the affected capability and fail closed, or reject the broader operation according to the public contract and repository policy.

Hard aborts and assertions belong only to genuine internal invariants and only where the repository uses them. User-controlled or public failures must follow the public error path.

## Safety and security

Use repository-native parameterization, escaping, quoting, encoding, path handling, and redaction whenever untrusted data crosses a command, query, markup, URL, regular expression, template, file, or serialization boundary.

Validate declared lengths, counts, keys, nesting, and framing before trusting them or performing disproportionate allocation or mutation; incremental parsers must enforce checked limits as they proceed. Bound resource use without changing promised semantics. Treat checksums as integrity evidence, not structural validation or authorization.

For bounded subprocesses, streams, timeouts, and cancellation, use the repository and runtime's ownership, drain-or-cancel, reap, bounded-wait, cleanup, and redaction facilities. Each operation must release its own resources promptly without deadlocking on backpressure, leaking its deadline into later work, exposing private output, or cancelling unrelated work.

In soundness, entailment, authorization, or safety decisions, model an internal failure conservatively rather than collapsing unknown into an unsafe negative or positive answer.

Unless the fixed contract and repository already require otherwise, do not add runtime dependence on network access, credentials, absolute host paths, a writable home directory, undeclared environment variables, privileged ownership, or persistent process state. Route writes through caller-supplied paths, repository-owned locations, or the language's normal temporary-storage facility, following repository permission and cleanup conventions.

---

# 8. Keep the implementation repository-native and proportional

Make the result look like ordinary work by a maintainer of this project.

- Match local naming, visibility, type, error, import, formatting, documentation, and license-header conventions.
- Reuse maintained helpers and abstractions when they preserve the required semantics.
- Keep helpers cohesive and meaningfully named; avoid thin pass-through layers and duplicated bodies.
- Decompose by repository and runtime concepts.
- Keep comments only where the repository expects them and where they explain a non-obvious invariant, tradeoff, compatibility rule, or safety reason.
- Remove narrated steps, restated code, commented-out code, debug output, placeholders, and temporary instrumentation.
- Remove unused imports, fields, variables, branches, buffers, registrations, and bookkeeping.
- Remove broad failure suppression, unexplained constants, speculative fallbacks, and defensive branches with no contract or repository basis.
- Avoid new dependencies unless the implementation genuinely needs them and the repository admits them; update the repository's dependency records consistently when one is necessary.
- Keep required public documentation and generated outputs synchronized with source.
- Keep production paths, identifiers, comments, diagnostics, and documentation repository-domain; do not add validation-only or authoring-only markers to production artifacts.

Record every package, workspace member, plugin, toolchain component, generator, system or native library, feature flag, runtime tool, and manifest or lock change newly required or activated by the solution. Record the exact version when the repository fixes one; otherwise record its maintained version range, channel, wrapper, lock, or other resolution authority, the observed resolved version, and the repository-native resolution or build route. Keep downloaded artifacts and environment provisioning out of solution-owned files. Return this environment record, or state explicitly that the solution introduces no such delta.

## Honest implementation footprint

Keep every causally necessary solution-owned change and add nothing solely to enlarge, fragment, or decorate the implementation. Let the repository architecture determine the natural footprint. A compact complete implementation stays compact, and a genuinely broad implementation is not trimmed defensively. If the complete implementation is unexpectedly small, report that fact instead of inflating code or expanding the fixed contract.

Do not reorder, rename, reformat, or refactor unrelated code. Avoid wrapping a large unchanged block when a smaller control-flow change can preserve it. Every changed region must be necessary to the public behavior or its repository integration.

Do not special-case known fixtures, detect whether validation is running, or hard-code expected examples. Fix the production behavior at its authority.

Before freezing the implementation, inspect the complete working-tree delta from the saved pin. The combined delta must equal exactly the frozen test-owned state plus the intended solution-owned changes, with no cache, build product, editor residue, temporary probe, local path, or unrelated file. Separately project the solution-owned delta and confirm that it contains only intended solution work. Any test-owned byte or mode drift is an earlier-artifact defect, not solution work.

---

# 9. Verify the implementation, not merely its exit status

Use the repository's own validation conventions. Every command or probe must name the changed behavior, integration seam, regression risk, or generated artifact it proves. Reuse unchanged revision-bound evidence instead of rerunning unrelated work.

Bind canonical completion evidence, and any earlier result reused toward completion, to the full commit in `Base Commit.txt`, the current solution-owned content-and-mode identity, the frozen test-owned identity when present, the exact exercised solution-only or combined tree identity, the invoked command, status, and structured result. Disposable diagnostics need only enough state and command context to reproduce the finding. Final validation evidence must name the frozen solution identity returned by this stage. A path inventory or successful summary without those state identities is insufficient for later reuse.

Run, as applicable:

- repository-native formatting, import, lint, type, static-analysis, warning, compilation, and build checks for the changed surface;
- a meaningful regression surface covering the touched authorities and their direct consumers;
- the Stage-02 `base` and `new` behavioral modes with the solution present;
- public behavior through each contracted route, representation, mode, and lifecycle state that uses a materially distinct production path; and
- generated-output freshness.

Begin with affected repository-native checks and expand only as the evidenced blast radius requires. Run the complete repository suite when it is the normal practical gate or when a shared change makes narrower validation insufficient. Record only material exclusions that could plausibly observe the changed seam and why they cannot. Reproduce a failure against the untouched pin before excluding it when its origin is uncertain or it could plausibly be caused by the solution. Never dismiss a failure in a touched path or exclude a check because the implementation breaks it.

The production implementation must not depend on test-owned source, fixtures, registration, configuration, dependencies, or harness behavior. Establish that through the smallest repository-native production build and regression check that can expose such coupling; use a disposable solution-only tree only when the combined working tree could mask it. The current combined tree must pass the Stage-02 behavioral modes. A deliberately superseded pre-existing expectation may remain diagnostic in a solution-only tree, but it must not excuse a current combined behavioral failure.

Attribute diagnostics to the current change. A pre-existing warning elsewhere is not a new defect; an unused import, dead field, type erasure, stale generated output, or warning introduced by the solution is.

Inspect the executed scope, counts, warnings, diagnostics, state, and public output rather than trusting a summary alone. Contradictory fields, stale results, a run that never reached the current implementation, or a successful syntax check are not correctness evidence.

Where incremental output, installed packages, generated files, caches, or stale binaries could mask source changes, validate from the smallest clean state that proves the executed artifact consumes the current solution-owned files.

Repeat stateful, concurrency-sensitive, restart-sensitive, or nondeterministic behavior only when those properties are material, and only enough to establish stability. Record an applicable unexercised state as unproved rather than passing. Stop when the affected native checks and Stage-02 behavior are clean and no concrete implementation risk remains unresolved.

## Independent proof

Use an independent probe only for a named material semantic risk that repository-native validation and the Stage-02 behavior do not already decide. Choose the smallest discriminator suited to that risk, such as:

- a small brute-force model for an optimizer, planner, or scheduler;
- a simple interpreter or state machine for complex semantics;
- differential comparison with a compatible authoritative implementation or backend;
- fixed conformance vectors for a standard, codec, or numeric stream;
- metamorphic and conservation invariants;
- a focused restart, rollback, failure-injection, concurrency, or lifecycle probe.

An independent model must not call the implementation path it is checking, and a round trip needs an external anchor when both directions can share the same defect. Temporary probes and instrumentation do not belong in production files unless the repository normally maintains them. Do not create a broad proof framework when a focused repository-native observation resolves the risk.

---

# 10. Review the frozen implementation

Freeze the complete solution before making review edits. Review the frozen delta once through four lenses.

## Contract read

- Does every public promise map to concrete, reachable code?
- Are all names, defaults, shapes, boundaries, errors, and preservation rules fixed by the contract or repository implemented?
- Is any requirement implemented only for the currently exercised subset?
- Does the solution add any observable behavior the contract and repository do not license?

## Ripple read

- Did every applicable public, parallel, fallback, generated, persistence, and lifecycle route reach the same semantic authority?
- Did every new kind reach its applicable consumers, copies, registries, serializers, and shipped forms?
- Did untouched siblings or internal transitions retain an older path that bypasses the feature?
- Are construction, cloning, reset, recovery, and teardown values correct at every call site?

## Adversarial read

- What applicable boundary, invalid, repeated, or combined state can still violate a public promise?
- What applicable representation, ordering, failure, restart, or concurrency condition can change the result?
- Can an optimization, fallback, cache, or permissive decoder silently change semantics?
- Can untrusted input escape validation, allocate excessively, collide in identity, or cross an output boundary unsafely?

## Maintainer read

- Does every changed hunk serve the feature or its necessary integration?
- Does the architecture extend repository authorities rather than bypass them?
- Are decomposition, comments, names, errors, and dependencies natural for this area?
- Is anything dead, duplicated, warning-producing, over-exported, speculative, or harder than necessary?

When an independent read-only audit is available, perform it once against the frozen solution-owned delta. Ask the auditor to map the contract, inspect integration ripples, and challenge the design with repository-plausible probes. The auditor must use the exact current source and must not edit the shared tree.

Fix all substantiated defects in one coherent batch. Treat any failed example as a specimen: repair the governing cause and inspect only sibling routes or states that the same cause can affect instead of special-casing the example. Inspect the edited areas and their affected ledger and ripple entries, then rerun the invalidated validation once. Reopen the full review only if the repair changed the architecture or expanded the semantic reach.

---

# 11. Return the solution

Return the solution only when:

- every public obligation maps to complete, reachable production behavior;
- every applicable route and integration seam uses the intended semantic authority;
- boundaries, errors, interactions, lifecycle, persistence, determinism, and security are correct where applicable;
- existing supported behavior is preserved except for explicit changes;
- every applicable repository formatting, static, build, regression, behavioral, and freshness check is clean, with only exclusions that satisfy the evidenced unrelated-failure rule;
- independent proof has been performed where the semantic risk warrants it;
- no irrelevant change, dead state, warning debt, duplicate pipeline, fixture-aware shortcut, non-native boilerplate, narrated comment, or unnecessary complexity remains; and
- the frozen review has no substantiated unresolved defect.

Return:

1. **Earlier-artifact repairs:** every Stage-00, Stage-01, or Stage-02 correction, its concrete evidence, and the affected earlier checks repeated; state explicitly when there was none.
2. **Solution-owned files:** every created, modified, deleted, or renamed solution-owned path, its operation and purpose, both sides of each rename, resulting file type and mode, and the aggregate solution-owned content-and-mode identity, distinguishing production code, configuration and integration, mechanically forced existing-baseline maintenance, generated output, and required public documentation; identify the exact solution-owned regions and independent-projection evidence for any unavoidable shared textual path.
3. **Contract mapping:** a concise public-promise-to-production-code map.
4. **Integration evidence:** the applicable routes, state transitions, representations, generated forms, and compatibility paths checked.
5. **Validation evidence:** the repository-native checks exercised and their current results, each bound to the saved pin and exact test-owned, solution-owned, solution-only, or combined state identities that apply, including every justified exclusion.
6. **Independent evidence:** the oracle or probe used and its result when applicable; state explicitly when no unresolved material risk required one.
7. **Environment record:** the complete dependency and tool delta introduced by the solution, or an explicit statement that it introduces none.

Do not append private brainstorming, unrelated research, or claims for work that was not exercised. If completion is blocked, return all blockers together with the exact contract decision, repository fact, implementation change, or validation capability needed to resolve each one.
