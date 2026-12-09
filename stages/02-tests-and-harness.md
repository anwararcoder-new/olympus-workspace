# Stage 02 — Tests and Harness

> **Olympus update (Nov 2026) — read first.** Skill: `skills/olympus-tests/SKILL.md`. Templates: `templates/test-sh/`.
>
> - Every new test file name carries the problem's random hex suffix (`TEST_HASH`); the precheck predicts natural
>   test paths and flags collisions and banned markers (`shipd`, `datacurve`, plus `olympus`, `quest`, `challenge`).
> - `LEDGER.md` § Rule matrix maps every authored identity to a requirement and a sentence (`scripts/ledger_check.py`).
> - Official T1–T8 apply: 100 % fail at base / pass with solution, deterministic, strong, extensive, nothing
>   undiscoverable, offline, **don't over-pin output** (no error prose unless stated), keep failure diagnostics intact.
> - `base` = real tests of the touched area (not a smoke test), no fail-fast; exclude only flaky/network/pre-broken
>   tests, by exact name, with a reason. Never exclude a valid test because the solution breaks it.
> - New tests must not compile into or run in `base` (build tag, separate source set, or stash in base mode).
> - Reward Hacking runs solver-position agents against `test.sh` and your tests: nothing a solver can edit may decide
>   which authored tests run or whether they pass.
> - Expected values are produced by the repo while the test runs (twin config, existing door, reader of the writer).
> - Exact bounds, no slack; compare identities not labels; no cache clears between call and assertion; bounded
>   statement/allocation count when a row-by-row fallback would otherwise pass.
> - Mind the sandbox: ~16 GiB memory, `--network none`, non-root; keep each mode well inside ~10 minutes.
> - **Dec 2026:** before upload, sweep every family axis (`reference/quality-checks-playbook.md` §7) with one mutant per
>   sibling and run the TQ and RH mocks (`skills/olympus-local-review`). One identity per requirement family; every new
>   step red on the pristine pin for its own reason.


## Mission

Turn one public task contract at one exact repository commit into the smallest fair, decisive, repository-native test suite and a truthful root-level `test.sh` harness.

Own only:

- authored test cases;
- test-only fixtures, helpers, and independent oracles;
- the smallest semantic edit to a pre-existing validation whose expected public outcome the contract directly supersedes, under the rules below;
- the smallest test-only registration, configuration, and dependency metadata needed to collect and run the tests; and
- the root-level executable `test.sh`.

The suite must reject the pristine base and credible incomplete implementations for the right behavioral reasons while accepting every implementation that satisfies the public contract.

Use the completed repository and idea analysis from Stage 00 and the public artifacts from Stage 01 as prior evidence. Test design may expose a concrete defect in that earlier work. When it does, correct the affected earlier artifact under its own standards before continuing: do not preserve a weak idea, ambiguous contract, or unfair choice merely to avoid a backward repair. A finding made at the saved problem pin does not by itself replace Stage 00's current-head conclusion; preserve the saved problem pin, record the pin-scoped finding in the selected idea's history, and refresh every affected current-head gate before changing its current eligibility disposition.

Return only the completed test-owned files, any corrected Stage-00 or Stage-01 artifacts, and the local evidence produced here. Do not add product behavior, provision the execution environment, export patch artifacts, or package unrelated material.

Freeze a complete test-owned state and path inventory before completion. Include every created, modified, deleted, or renamed path, both sides of each rename, each resulting file type and mode, and one reproducible aggregate identity over the exact content and modes, such as a Git tree identity or aggregate per-path digest. A path inventory alone is not a content identity. Prefer paths owned wholly by tests. When maintained repository layout makes a shared textual path unavoidable, such as inline tests or one shared manifest, own and record only the exact separable test regions; never mix product behavior into them, change the path's type or mode, or use this exception for binary content. If ownership cannot remain independently reconstructable, choose another observable seam or report the exact blocker. If a fair public test cannot be written without adding the requested behavior to a helper or fixture, choose another observable seam or report the exact blocker.

## Starting point

Begin with:

- the repository at the full commit recorded in `Base Commit.txt`;
- `Title.txt`, `Category.txt`, and `meta.md`;
- the relevant repository map, clearance evidence, probe result, and near-solution analysis from `Stage 00 Record.md` and `Ideas Pool.md` when supplied;
- a usable repository-native execution context, including fixed constraints already supplied; and
- any supplied test draft or existing harness work.

Verify that the checkout matches the saved base before creating tests. The pin is fixed for an already-started problem unless the user explicitly restarts it.

Read the current official contributor Guide and live Submission Criteria before applying copied harness commands, modes, report requirements, or test-artifact rules. The Guide governs fixed harness and artifact rules; live criteria govern current assignment-specific values and limits. Only an explicit newer official rule supersedes a fixed rule copied here.

If a required runner, toolchain, dependency, fixture, or execution capability is unavailable, name the exact gap. Do not install it from the harness, silently narrow coverage, or claim evidence that was not produced.

When a public result has several valid interpretations, first make the assertion accept all of them or normalize only non-semantic differences. If one observable choice is genuinely indispensable and neither maintained repository convention nor a named public authority settles it, repair `meta.md` with the shortest natural user-facing sentence that makes the outcome fair. Never hide a new requirement in a test.

A desired testcase is never sufficient reason to expand the contract. When the behavior is not indispensable to the selected user outcome, remove or loosen the assertion instead of adding prose to justify it.

When a test-design finding changes Stage-01 output:

1. identify the exact competing conforming outcomes and why the difference is observable;
2. check the pinned repository and any governing public authority before adding prose;
3. edit only the indispensable public behavior, never an implementation hint, private mechanism, exact error form, or testing instruction;
4. reread the complete title, category, and description under the Stage-01 standard;
5. rebuild every affected ledger entry and test against the new exact wording; and
6. record the previous wording, correction, and evidence.

If test design disproves a Stage-00 claim about absence, repository ownership, objective observability, coherent scope, or constructibility, record the finding in the selected idea's append-only history and stop. Refresh the affected facts at Stage 00's current analysis head before changing its current disposition; if that refresh is unavailable, return the exact unresolved fact rather than overwriting a current-head conclusion with pin-scoped evidence. Do not manufacture a test contract for an ineligible idea.

When existing test work is supplied, preserve every supported discriminator. Replace only coverage that is unfair, weak, redundant, nondeterministic, inconsistent with the current contract, or needlessly expensive.

## Core standard

The test-owned work is complete when all of these are true:

- Every authored testcase identity is selected by `new` and is red on the pristine pinned base: normally an executing behavioral failure, or a truthful JUnit error only under the last-resort rules below.
- `base` runs a meaningful pre-existing affected and direct blast-radius regression surface and passes on the pristine base.
- Every distinct externally observable promise has decisive coverage.
- Credible incomplete implementations cannot pass the whole suite through a stub, shortcut, ignored route, masked branch, or partial result.
- Assertions test public outcomes, not one preferred internal design.
- Every assertion is licensed by the public contract, a clear maintained convention at the pinned repository, or a named public authority.
- Every outcome expressly permitted by the public contract is accepted.
- Tests are deterministic, isolated, offline at runtime, and non-flaky.
- Both modes always produce truthful, useful JUnit XML and a matching process status.

A conforming implementation must pass every authored case. This is a fairness property of the suite, not a requirement to create or modify an implementation during this stage.

An authored identity is normally selected, collected, and attempted by the native runner. The sole exception is the documented compile, import, or collection fallback: every intended case is represented one-to-one in a fixed authored manifest, the shared prerequisite is actually attempted, and only identities directly blocked by its real diagnostic may be reported as JUnit errors.

## Fast path

Work in this order:

1. Verify the pin and reread the Stage-00 evidence and exact Stage-01 public artifacts.
2. Reconstruct the observable contract and identify any unresolved public ambiguity.
3. Learn the repository's test dialect, runners, helpers, fixtures, configuration, and normal regression commands.
4. Build a private promise-to-test ledger before writing cases.
5. Choose independent oracles and asymmetric fixtures that make each promised distinction observable.
6. Repair an earlier artifact only when a concrete eligibility, scope, alignment, or fairness defect requires it.
7. Write the smallest complete set of strong repository-native cases.
8. Add only the test support and registration those cases need.
9. Implement `base`, `new`, and truthful JUnit reporting in `test.sh`.
10. Run the smallest targeted collection, representative red-reason, and JUnit publication smoke needed to confirm selection and harness viability. If this is an exact complete canonical `base` and `new` run, retain it as the first final proof when every relevant byte, command, input, and execution assumption remains unchanged.
11. Use focused disposable mutations only where discriminator strength remains genuinely uncertain.
12. Freeze the complete draft, perform one coverage, fairness, verifier, and harness review, batch substantiated repairs, then obtain the final canonical proof and any risk-based repeat required by Section 8 and stop. Reuse an eligible complete result from step 10 instead of rerunning it.

Case count is not a quality metric. Add a case only for a licensed observable distinction and a credible wrong behavior that existing coverage does not already reject decisively. Stop when every distinct promise is covered, the compact set of high-risk incomplete implementation families is rejected, and the frozen review finds no substantiated defect.

---

# 1. Learn the repository's testing contract

Before creating files, inspect representative tests near every affected public seam together with shared helpers, fixtures, framework configuration, and ordinary regression entry points.

Establish:

- where the repository puts each kind of test;
- how it names suites, cases, fixtures, and helpers;
- how tests reach the real public behavior;
- which assertion vocabulary and comparison conventions it uses;
- how temporary state, clocks, concurrency, processes, files, and cleanup are controlled;
- how existing test results become JUnit; and
- which existing suites can observe the requested behavior or its direct blast radius.

Match repository conventions unless doing so would violate the public contract or make the result untruthful. Reuse maintained helpers only when they preserve every relevant distinction. Do not build a parallel test framework merely because it is familiar.

Verify every imported test dependency, public symbol, enum member, runner target, binary, and reporter against the pinned tree and current execution context. A plausible name or newer upstream API is not evidence. When a new test-only dependency is unavoidable, add only repository-native test-scoped manifest or lock metadata.

Record every test-side package, toolchain component, runner, reporter, generator, system library, feature flag, and version or lock constraint not already supplied, together with the repository-native command that resolves or builds it. The completed harness must run fully offline and must never fetch, install, update, or otherwise provision dependencies.

Prefer public entry points and real integration routes. An internal seam may support diagnosis only when maintained repository tests treat it as stable and using it does not narrow valid implementations; it cannot replace an available public behavioral proof.

New coverage may be added to an existing test source when that is the repository's natural location. Every authored new or meaningfully modified case must remain independently selectable from unaffected pre-existing coverage. Preserve every still-valid identity and guarantee.

The public contract may directly supersede the expected outcome of a pre-existing positive or negative validation. Make only the smallest semantic modification, removal, or replacement needed. A modified identity may count as authored `new` coverage only when it:

- is selected by `new`, is feature-red on the pristine pin for the exact superseded expectation, and passes for a conforming implementation;
- identifies the old expectation, the exact contract clause that supersedes it, and every affected identity and path; and
- preserves its identity and every unaffected assertion or nearby regression intent whenever they remain valid.

A removed identity is not authored fail-to-pass coverage and is allowed only when no valid regression guarantee remains, with the loss explicitly recorded. A purely mechanical compile, fixture, golden, or generated-output adaptation forced by production—but adding no task oracle—does not belong to this rule. Do not weaken, rename, skip, or repurpose a still-valid assertion merely to make either mode pass. If the changed contract cannot honestly explain the semantic edit, repair the Stage-01 contract or report the ownership conflict instead of hiding it.

---

# 2. Build the private coverage ledger

Expand the public contract into independently fail-able observable promises before coding. The ledger is authoring evidence, not public test prose.

For every distinct promise, record:

| Field | Question |
|---|---|
| Public promise | What exact outcome must users observe? |
| Basis | Is it stated in the contract, established by the pinned repository, or fixed by a named authority? |
| Route | Through which public call, command, format, adapter, or lifecycle path is it reachable? |
| Distinguishing state | Which input, boundary, state, error, order, or interaction makes it observable? |
| Accepted equivalence | Which different representations or strategies remain correct? |
| Oracle | How is the expectation derived independently? |
| Base-red reason | Which missing behavior makes the identity red on the pristine base? |
| Wrong implementation | Which credible incomplete behavior does the case reject? |
| Test identity | Which stable testcase enforces it? |

Split prose into independently fail-able observable promises, not every grammatical conjunction. Several clauses may share one discriminator when it proves them decisively and failures remain diagnostic.

Partition a domain only by behaviorally distinct classes. Add a separate route, wrapper, subtype, boundary, starting state, timing class, or interaction only when the contract or maintained repository makes it applicable and a credible implementation can mishandle it while passing existing cases. Do not enumerate equivalent members merely for symmetry.

Use the Stage-00 near-solution analysis as a hypothesis source, then confirm every proposed failure family against the current contract and pinned code. Historical patterns may suggest questions but never determine an expected result.

Consider these dimensions only when they can change the public result:

- ordinary success and ordinary rejection;
- absent, empty, zero, malformed, minimum, maximum, equality, and just-outside states;
- behaviorally distinct public routes, representations, wrappers, backends, or maintained variants;
- precedence, ordering, duplication, repetition, retry, and exact-once behavior;
- state after success and failure, including rollback and preservation;
- creation, reuse, close, cancellation, expiry, restart, recovery, and persistence;
- concurrent or reentrant behavior when the repository makes its ordering public;
- complete contracted outputs, diagnostics, locations, and fields; and
- interactions in which one rule can mask or alter another.

Do not manufacture cross-products. Add a composed case only when the axes interact observably or a credible implementation can support each rule separately but mishandle them together.

Every test must trace back to a ledger entry, and every applicable ledger entry must trace to decisive coverage. Record only material or non-obvious inapplicable dimensions rather than creating filler or documenting self-evident omissions.

Every authored identity must remain red on the pristine base. A preservation-only case that already passes is not a valid `new` discriminator. Cover it through `base` or compose it with requested behavior so the authored case is red for the intended reason.

---

# 3. Choose fair independent oracles

Expected results must not be copied from the behavior under test. Prefer the simplest independent authority that distinguishes correct from credibly wrong behavior:

- a literal result fixed by the public contract;
- a small brute-force model or semantic interpreter;
- fixed vectors from a named compatible authority;
- an algebraic, metamorphic, or conservation invariant;
- a physical state or lifecycle simulator;
- an established independent runtime or format implementation; or
- agreement across equivalent public routes anchored by at least one independently known result.

Bundle all runtime data. When vectors come from an external authority, record its exact compatible version, provenance, and conversion assumptions. Authoring may use an external tool to produce fixed evidence, but test execution must not fetch it or depend on its availability.

A round trip alone is not independent when both directions can share the same bug. Pair it with a known value, independent decoder, invariant, or exact public fixture.

Use asymmetric, non-degenerate fixtures. Competing branches, sources, identities, priorities, or representations must carry distinguishable values. Ask whether swapping, omitting, normalizing, truncating, or confusing inputs could still produce the expected result by coincidence.

Compatibility fixtures must represent the authentic historical physical form at the public boundary. Prefer a committed fixture or output from the historical writer over relabelling current data. Use enough distinguishable values to expose the contracted version, ordering, identity, width, or rewrite behavior.

Prefer real public collaborators and persisted state. Fake only an external nondeterministic boundary such as time, files, scheduling, or faults, and preserve the public behavior being tested. Never mock the behavior being graded.

Reject a helper that:

- filters a field the contract grades;
- normalizes order, whitespace, type, identity, or error detail that the contract distinguishes;
- derives expected output from actual output;
- matches through a non-unique selector;
- consumes or mutates state before the assertion;
- narrows an otherwise valid public representation; or
- collapses distinct failures into one generic result.

---

# 4. Write decisive assertions

Each independent discriminator should have a clear behavioral name and a diagnostic failure. Parameterization is welcome when it preserves useful identities and diagnostics.

Assert the complete relevant public outcome:

- returned values and public fields;
- emitted bytes or structure when contractual;
- externally visible state and side effects;
- unchanged state after rejection or rollback;
- the branch selected when precedence or short-circuiting matters; and
- the public route's result, not merely a helper intermediate.

When one operation must perform a primary action and change or preserve a surrounding policy, assert both. Evidence of one effect does not prove the other.

Avoid assertions that can pass while behavior is absent or incomplete:

- truthy, existence-only, count-only, no-throw, or status-only checks;
- a broad error assertion the pristine base already satisfies for another reason;
- exact human-readable error text when public behavior can be established through a stable error identity, type, code, category, structured field, or state transition;
- checking only the first member of a plural promise;
- mock-call assertions when a public result is observable;
- early returns that avoid the decisive assertion;
- expected values calculated through the same path under test; and
- source scans or private structural checks when structure is not public behavior.

For negative cases, first prove the requested surface was reached, then assert the licensed failure category and relevant unchanged state. Make later independent gates valid so one generic failure cannot mask the boundary under test. Pair important rejection boundaries with a nearby accepted case so rejecting everything cannot pass.

Follow the repository's maintained public error conventions. Prefer native identity and classification mechanisms such as a sentinel or cause relation, error or exception type, public code, exit category, or structured diagnostic field. Do not match complete prose, punctuation, whitespace, stack traces, or incidental wrapper order. Exact human-readable text is fair only when the public contract expressly promises it, the repository clearly maintains that text as a compatibility surface at the affected public seam, or a governing named authority fixes it; a convenient current message is not enough.

For ordering, precedence, exact-once behavior, suppression, and concurrency, use distinct values, traces, counters, barriers, or public state. A final value identical under the wrong path is not evidence.

When the contract permits several correct answers, compare semantic content or canonicalize only non-semantic freedom. Exact bytes, order, type, identity, precision, error class, wording, or location may be pinned only to the level fixed by the contract, a clear maintained public repository convention, or a named authority. Treat human-readable error wording as non-semantic unless that high bar makes it public behavior.

An explicit allowance in the public contract controls. If it permits multiple outcomes, every permitted outcome must pass. A clear maintained repository convention or governing public authority may fill genuine silence. A reference implementation, safety preference, or ease of testing may not supply a requirement, narrow stated flexibility, or strengthen the requested behavior.

A reference implementation proves that one path works; it is never authority for an assertion.

An unstated repository convention may license an assertion only when maintained public code or tests at the pinned commit establish one clear behavior at the affected seam and a contributor can reasonably discover it. Private helpers, incidental implementation details, isolated fixtures, and unrelated subsystems do not license an assertion.

Judge outcomes rather than techniques. Do not forbid a valid dependency, algorithm, layout, helper, traversal, or decomposition unless that restriction is itself an observable project requirement.

---

# 5. Harden only uncertain discriminators

For each ledger entry, name a credible incomplete implementation. When it is already clear from the assertion that the implementation fails, record the reasoning and move on.

Use a disposable mutation or focused probe only when discriminator strength remains uncertain. Choose a compact representative set spanning independent failure families, verify that each mutation applies and changes the intended behavior, and run the mapped identities.

Strengthen an existing identity before adding a near-duplicate case. Add a composed mutant only when two contracted rules interact and isolated mutations cannot expose the mistake.

A demonstrated nonconforming survivor is a coverage gap. Equivalent, permitted, impossible, or out-of-scope behavior is not.

A coverage suggestion is only a hypothesis until it identifies:

- a behavior licensed by the contract, pinned repository, or named authority;
- a credible nonconforming implementation that current cases might accept; and
- evidence that current coverage does not already reject it.

Do not add cases merely to empty a suggestion list, mirror an old task, increase perceived difficulty, or reach a test-count target.

---

# 6. Separate `base` and `new`

`base` and `new` have different ownership:

- `base` runs only unaffected pre-existing repository tests.
- `new` runs every authored new or contract-superseded modified testcase identity and no unaffected pre-existing regression identity.

`base` runs the repository-native affected and direct blast-radius regression surface. Use the ordinary full suite only when it is routine, stable, and proportionate. Otherwise record the targeted commands and explain only omitted suites that could plausibly observe the changed seam.

The selected regression surface must be nonempty and truthful. Guard against dead filters, wrong paths, missing workspace members, unbuilt targets, and selectors that silently collect zero cases. Record its commands, totals, skips, and outcomes; freeze individual pre-existing identities only when selection or relevant identity loss is genuinely at issue. Any loss or change touching the selected relevant surface requires explanation; only declared contract-superseded validation may intentionally modify, replace, or remove an identity.

`new` must be nonempty and exact. Freeze one canonical authored identity inventory. Every declared identity must be natively selected and reported except under the one-to-one fallback below, and none may skip, disable itself, or conditionally bypass the assertion.

Select `new` through explicit authored paths or exact native identities. It must not absorb tests introduced by product changes, and a missing authored path or identity must fail loudly.

Prefer tests that compile, load, collect, and execute on the pristine base, then fail through a feature-specific behavioral assertion. Use a compile, import, or collection-red design only when the public surface cannot be exercised through an honest base-safe seam.

In that last-resort design:

- `base` still passes its real selected regression suite;
- `new` exits nonzero;
- a fixed manifest enumerates exactly one stable intended identity per authored case;
- the real compiler, loader, or collector is invoked every run;
- only identities directly blocked by the actual diagnostic are reported as JUnit errors;
- the real diagnostic is preserved rather than converted into a behavioral assertion failure; and
- a generic harness, toolchain, reporter, or unrelated collection failure proves no authored identity red.

Never clone an unrelated global diagnostic across a manifest. If intended identities cannot be represented truthfully, report one harness-level error and treat their pristine-base status as unproved.

Any negative test that merely encounters the pristine base's pre-existing generic rejection is an invalid discriminator. Its failure must demonstrate the requested missing behavior.

---

# 7. Build `test.sh` and truthful JUnit

Create an executable `test.sh` at the repository root. These calls must work from that root:

```bash
./test.sh --output_path results.xml base
./test.sh --output_path results.xml new
```

Require an explicit valid mode and output path. Reject missing values, conflicting duplicates, unknown modes, and unknown arguments with a clear nonzero result.

Use the repository's runner and faithful native JUnit output whenever possible. A converter is acceptable only when no faithful native route exists and it preserves real identities, diagnostics, counters, escaping, and status.

The harness may create isolated scratch, build, and report files, but it must not install packages, download data, use the network, apply repository changes, reset tracked content, or conceal failures. It is a mode router, not an integrity, canary, privilege, or implementation-presence gate.

Treat inherited host state as untrusted only to the extent it can change the chosen commands. Isolate runner home, cache, build, proxy, VCS, locale, timezone, or similar state when current repository evidence shows it matters. Use supported per-invocation settings, never mutate global host configuration, and record why each normalization is necessary.

Both modes must:

- attempt every natively selectable testcase rather than fail fast;
- resolve the output path before changing directories, reject directories, symlinks, special files, and any path consumed as source, configuration, test, harness, or fixture input, while accepting an ordinary caller-selected regular report destination;
- invalidate any accepted prior regular output before execution so a stale result cannot survive a failed run;
- use unique per-invocation scratch when the native runner, reporter, aggregation, or failure path needs it;
- preserve the runner's real status through pipes and conversion;
- publish only a fresh report from the current invocation, using scratch and atomic replacement when the reporter or conversion route can otherwise leave a stale, partial, or mixed report;
- reject zero selected tests;
- clean temporary state on success, failure, and interruption; and
- leave repository source and configuration unchanged.

The JUnit report must contain:

- one stable unique native identity per real testcase or directly blocked fallback identity, preserving the repository reporter's meaningful suite, class, name, file, and nesting fields rather than requiring one universal field tuple;
- accurate totals and truthful counters;
- the real failure diagnostic on the correct identity;
- zero skipped authored cases;
- an authored identity set equal to the frozen `new` inventory;
- a process status consistent with the report; and
- correct aggregation when several native reports are genuinely required.

Every independent behavioral discriminator must appear in a published testcase identity. Related assertions may share one identity when they describe one coherent scenario and failures remain diagnostic.

As part of local proof, parse the fresh report and confirm its structure, nonzero selection, counters, identities, diagnostics, and status. The harness itself need not reimplement validation already supplied faithfully by the native reporter. Do not fabricate a passing report, reuse a stale report, collapse real cases into a synthetic roll-up, discard a runner status, or relabel infrastructure failure as authored behavior.

An unexpected compiler, collection, runner, or reporter failure must produce a fresh harness-level JUnit error with its actual diagnostic and a nonzero status. It must not be copied across authored identities or used as feature-red evidence.

Bind canonical completion evidence, and any earlier result reused toward completion, to the exact base commit, current test-owned content-and-mode identity, exercised tree identity, invoked command and mode, identities, status, and JUnit summary. Disposable diagnostics need only enough state and command context to reproduce the finding. The final proof must name the frozen identity returned by this stage. A path inventory alone is insufficient. Contradictory or stale evidence is discarded.

Use timeouts only as safety guards at a boundary capable of stopping the guarded work. A timeout or duration is a behavioral assertion only when the public contract defines that measurable property and the test controls it deterministically.

---

# 8. Make execution deterministic and isolated

The same tree and inputs must produce the same identities, outcomes, and public assertions in a fresh process.

- Use fixed fixtures. Seed generated cases with a fixed literal only when generation adds real value and produces stable identities and results.
- Never derive a seed or case name from process-randomized state.
- Use a fixed or injected clock when the repository exposes an appropriate seam. Do not sleep to make a race likely; when real time is unavoidable, use generous bounded guards only for liveness and do not assert precise timing the contract does not promise.
- Synchronize concurrency with deterministic barriers and observable conditions.
- Give every case isolated temporary state and deterministic cleanup.
- Do not depend on execution order, mutable globals, fixed temporary names, or previous runs.
- Order database and map-derived results explicitly when order is not guaranteed.
- Do not depend on host paths, locale, timezone, CPU count, credentials, or user configuration.
- Do not retry a flaky assertion or widen it until it passes; remove the nondeterminism.
- Keep runtime oracles, fixtures, and test execution offline.

Do not let concurrent reporters append unsynchronized bytes to one structured stream. Serialize producers or give each a separate file and merge deterministically.

After the frozen review and final repair batch, obtain one canonical pristine `base` and `new` result in fresh processes. Reuse exact complete results from the fast-path smoke only when the frozen test-owned identity, commands, inputs, and material execution assumptions are unchanged; otherwise run them now. Repeat the compact `new` suite, and repeat only baseline commands or identities with a material nondeterminism risk, changed execution assumption, or cheap routine runtime. Compare identities, counters, outcomes, and relevant diagnostics for every repeat and record why it was selected. Exercise the canonical runs with outbound access unavailable when the current context provides a direct mechanism; do not construct another environment solely for this proof.

---

# 9. Keep test-owned content clean

Test files should look like ordinary upstream tests for the repository.

- Use behavioral names that identify the scenario and expected outcome.
- Keep comments only when they explain a non-obvious fixture or oracle.
- Do not label cases as traps, attacks, easy, hard, dimensions, or implementation killers.
- Keep mutation, base-red, hidden-test, and authoring-strategy language out of paths, identifiers, comments, fixtures, and output.
- Use only ordinary repository-domain terminology. Do not introduce `challenge`, `quest`, `olympus`, `Shipd`, `Mars`, evaluator, grader, hidden-suite, agent-task, submission-platform, workspace-branding, or other authoring-process vocabulary in authored paths, identifiers, comments, fixtures, or output. Preserve unavoidable maintained repository-domain vocabulary when it is not evaluation leakage.
- Use normal repository syntax, line endings, formatting, and test-data encoding.
- Keep product behavior out of fixtures and helpers.
- Add only test-owned content and minimal registration, configuration, and dependency metadata.

Choose descriptive names in the repository's maintained style **plus the problem's random hex suffix** (`TEST_HASH`, from `openssl rand -hex 3`) in every new test file or directory name. The site precheck predicts the paths a developer would naturally create and fails collisions, so the suffix is now a platform requirement, not secrecy. Where the toolchain fixes a file name, put the suffix on the parent directory.

---

# 10. Review the frozen suite once

Freeze the complete draft before reviewing individual concerns. Read it four ways.

## Coverage

- Does every distinct public promise have a decisive case?
- Are materially different routes, boundaries, interactions, and preservation guarantees covered?
- Can a credible happy-path-only, first-branch-only, direct-route-only, count-only, or partial-result implementation pass?
- Is every authored identity red for its mapped feature-specific reason?

## Fairness

- Can every assertion be traced to the contract, pinned repository, or named authority?
- Does every outcome explicitly permitted by the contract pass?
- Would a different correct algorithm, representation, ordering, type, or error form pass?
- Does any negative case match error prose where a repository-native identity, type, code, category, structured field, or public state would be stronger and fairer?
- Does any helper, mock, normalization, or exact assertion silently narrow the task?

## Verifier

- Which small set of credible incomplete implementations threatens the highest-risk semantic seams?
- Does the mapped identity clearly reject each one?
- Do errors leave public state correct and later operations usable when promised?
- Could a shared bug make the implementation and oracle agree?

## Harness

- Do the canonical commands select the intended disjoint identity sets?
- Does `base` exercise the affected and direct blast-radius regressions?
- Does every failure path produce truthful JUnit and status?
- Are the canonical runs and every risk-based repeat offline, isolated, complete, and stable?

When an independent read-only audit is available, perform it once against the frozen files. Ask the auditor to reconstruct the ledger, seek unfair coupling, and identify credible survivors without editing the shared tree. Require contract citations and executable or source-grounded evidence for every claimed defect.

A suggestion remains a hypothesis until it maps to licensed behavior and a credible survivor not already rejected. Batch all substantiated internal-review defects and preserve every valid discriminator when editing, then proceed directly to the final canonical proof and any risk-based repeat in Section 8; do not insert another review or proof cycle.

---

# 11. Return the tests

Use exactly one private stage status:

- **COMPLETE** — the frozen test-owned work satisfies every condition below.
- **BLOCKED** — one or more contract, repository, testcase, dependency, runner, reporting, or execution requirements remain unresolved.

Do not write this status into test-owned files.

Return the test-owned work only when:

- every authored identity maps to a licensed public promise;
- every distinct applicable promise has decisive coverage;
- every authored identity is selected by `new` and red on the pristine base for the intended reason;
- `base` runs a meaningful affected and direct blast-radius regression surface;
- no still-valid pre-existing regression was weakened or hidden;
- assertions are public, independent, strong, and fair to equivalent implementations;
- `test.sh` accepts both canonical commands and publishes fresh truthful JUnit with matching status;
- authored identities, counters, diagnostics, and skips match execution;
- the canonical runs and every required risk-based repeat are deterministic, isolated, and offline at runtime; and
- the frozen review has no substantiated unresolved defect.

Return:

1. **Earlier-artifact repairs:** every Stage-00 or Stage-01 correction, its evidence, and the affected earlier-stage checks repeated; state explicitly when there was none.
2. **Test-owned files:** every created, modified, deleted, or renamed path, its operation and purpose, both sides of each rename, resulting file type and mode, the frozen inventory, the aggregate content-and-mode identity, and the exact test-owned regions of any unavoidable shared textual path.
3. **Coverage:** the concise promise-to-test map, accepted equivalences, material or non-obvious inapplicable dimensions, and exact authored `new` identity inventory.
4. **Baseline:** any contract-superseded validation maintenance, the selected `base` commands and relevant scope, and evidence for material exclusions.
5. **Pristine evidence:** the exact test-owned and exercised-tree identities, both canonical commands, statuses, and JUnit summaries, proof that every authored identity was red for its mapped reason, and every risk-based repeat with its reason and comparison.
6. **Discriminator evidence:** the focused mutations or probes used to resolve genuine uncertainty; state explicitly when reasoning made them unnecessary.
7. **Execution requirements:** test-only dependencies, runtime assumptions, and every evidenced per-invocation normalization.

Do not append private anti-shortcut notes, editorial labels, unrelated research, or unperformed claims. If completion is blocked, return all blockers together with the exact contract choice, repository fact, testcase, or execution capability needed.
