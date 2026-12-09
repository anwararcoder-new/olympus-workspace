# Stage 06 — Site Checks and Feedback Iteration

> **Olympus update (Nov 2026) — read first.** Skills: `skills/olympus-site-iteration/SKILL.md`,
> `skills/olympus-run-reader/SKILL.md`. Facts: `reference/platform.md`. Bar: `RULES.md` §1.
>
> - Agent bar (Dec 2026): Orion ≥ 4 runs (Vega runs no longer required); Orion ≤ 25 %; ≥ 1 solve (Orion or Vega);
>   **every Orion solve ≥ the live bar (design for 300K), or, with no Orion solve, the shortest Orion run ≥ the bar**.
>   Buy Vega one at a time only when 4 Orion runs have 0 solves. Nova is optional.
> - Before re-pressing any failed check, run its local mock (`skills/olympus-local-review`) and sweep the family.
> - Evidence comes from `scripts/fetch-info.py --problem-dir <problem>` (read-only, every tier): `site/report.md`,
>   `site/checks-view.json` (the CLI `checks view --json` schema, with `trialQa`), `site/runs-list.json`,
>   `site/agent-runs/`, `site/sync.md`. Older exports may use the site-export schema (`agentCriteria`,
>   `orchestratorReview`, `fpReview`); treat `trialQa` as the Trial QA controller when `fpReview` is absent.
> - **Trial QA** replaces the old manual review: 30 tokens up to 12 rollouts (+5 each), opens only when the run bar is
>   met, reviews every graded rollout for wrong passes and unfair fails, rewrites run verdicts when it fails, and
>   submitting after it passes **accepts and pays immediately** (no later human review).
> - The Auto Review `3/3/3` band references below apply only where the export still has `orchestratorReview`; when it
>   does not, the controlling quality results are the seven `dynamicChecks`.
> - Tests-only saves allow **Re-evaluation** of existing runs; description edits stale every run permanently.
> - Quick check (1 Orion) before a full batch; read its length and failure family first.


## Mission

Consume one exact Stage-00 through Stage-05 upload revision and its matching site, agent-run, and false-positive evidence. Bind and normalize all current findings before editing, batch causal repairs under their owning stages, run only delta sanity, freeze the next upload, and stop.

This stage optimizes for a correct next site run and eventual approval, not local proof volume, maximum testcase count, zero warnings, or cosmetic perfection. Before human review, make one deliberate Auto Review cleanup pass targeting `3/3/3`; the governing rule is in Section 5. A current demonstrated defect matters more than a number.

Stage 06 owns no problem artifact; all exports and ledgers are read-only or transient. Repairs use the owning earlier stage's authoring, contract, fairness, ownership, quality, and export rules, while this stage controls proportional verification and invalidation. Reopen an earlier terminal proof only when the current defect invalidated it. Never hand-edit generated patches or move a defect into another artifact.

Read the current Guide, Reviewer Guide, live Submission Criteria, and site-check descriptions first. Fixed official artifact rules control; live criteria supply assignment values. Check output is evidence, while public behavior comes from the task, maintained repository conventions, and named authorities.

## Inputs

Begin with:

- the canonical GitHub URL, `Base Commit.txt`, and exact uploaded `Title.txt`, `Category.txt`, `meta.md`, `test.patch`, `solution.patch`, and standalone `Dockerfile`;
- frozen Stage-02 through Stage-05 identities, commands, trees, environment evidence, and owner source capable of faithful patch regeneration;
- the complete `Checks.json` and any referenced Verifier Completeness material for that upload;
- the matching `agent-runs/`, cross-run, and false-positive exports when present; and
- the preceding upload fingerprint and disposition summary on later iterations.

An agent run normally supplies its evaluation, both JUnit reports, log, trajectory, candidate patch, complete diff, and identity. Missing material limits the conclusion; never fill it from another cohort.

Approved-problem exports are calibration evidence, not templates. Do not reread the whole approved corpus during every problem iteration.

## Terminal outcomes

Every invocation ends with exactly one of these outcomes.

### `COMPLETE`

Use `COMPLETE` only when the export binds to the exact current artifact bytes and its new-schema control plane agrees that normal submission is ready:

- `readiness.canSubmit` and `readiness.canSubmitWithoutBypass` are true, `readiness.isBypassed` is false, and no current readiness criterion is blocking;
- `scopeGate` is not in flight and has a fresh completed pass: `fresh`, `freshPass`, and `latestVerdict == "pass"`, with a completed passing `verdictRun`; verify `current` as the same authoritative run when it aliases that job;
- every readiness-required current `prechecks` and `dynamicChecks` result supports its rollup, including check-specific booleans rather than a generic all-true rule; stale optional history is ignored;
- when the export has `orchestratorReview`: Auto Review synthesis is `approved` and description/tests/solution reached `3/3/3` or every remaining lower-band reason received the Section-5 no-action disposition; otherwise all seven `dynamicChecks` (verifyTests, verifySolution, verifyFlakiness, descriptionQuality, solutionQuality, rewardHacking, verifyFairness) are current PASS;
- `agentCriteria.currentSubmissionType == "olympus"`, `allPassing` is true (or, in the CLI schema, readiness rows `agentFair`, `agentSolvable`, `agentCodenameCoverage`, `agentOrionPassRate`, `agentPassSequenceLength`, `agentNoCheating`, `agentNoEnvBlocker` all pass), establishing fairness, at least one solver, Orion ≤ 25 %, every Orion solve ≥ the live bar (or shortest Orion run ≥ the bar with no Orion solve), no cheating, and no environment blocker;
- `fpReview` (site export) or `trialQa` (CLI schema) is current, eligible, final, passed (`agentNoFalsePositives` = pass, "Every reviewed run was graded correctly"), and unchanged since its candidate passes, with no final confirmed functional false positive; and
- the readiness `rebuildSafe` and `harborSafe` criteria pass.

A current nested contradiction overrides a misleading aggregate. Otherwise, the site's readiness status controls: accepted warnings and caveats may remain after their final evidence is read and classified.

### `READY_FOR_SITE_RERUN`

Use this immediately after one coherent repair batch and its targeted local sanity checks. State that the previous JSON and cohort became historical when the artifact bytes changed. Freeze the new upload fingerprint, identify the exact content to paste or upload, list the invalidated checks, and stop.

Do not begin a second speculative audit, local solver replay, Docker matrix, or another repair cycle from stale evidence.

### `NEEDS_FRESH_EVIDENCE`

Use this for missing, pending, stale, errored, truncated, mixed, unbound, or insufficiently evidenced controlling results. The initial skeleton—pending readiness rows, empty `prechecks`, null scope or required Auto Review band/synthesis runs, pending agent criteria, or `fpReview.state == "not_run"`—returns here immediately with no ledger, repository work, Docker, or local agents. A fresh completed Verifier Completeness `INCOMPLETE` is a Section-6 semantic finding; a stale one is history.

### `BLOCKED`

Use this for a foundational issue that is not a bounded feedback repair: an ineligible repository, confirmed duplicate, wrong or unavailable base, invalid idea, unavailable owner source, a task requiring replacement, or a complete current cohort with no genuine solver and no evidenced artifact repair. Never silently repin or reroll unchanged agents.

---

# 1. Establish one immutable upload revision

Before reading findings, compute SHA-256 and byte size for every uploaded artifact listed under Inputs.

Build one transient fingerprint from ordered field names, sizes, digests, and available Stage-02 through Stage-05 identities. Exclude outer host modes when the site receives pasted bytes; patch bytes and reconstructed trees already protect repository modes. This fingerprint is the iteration's unit of truth.

Treat the new export's seven top-level sections as the control plane: `readiness`, `prechecks`, `scopeGate`, `dynamicChecks`, `agentCriteria`, `orchestratorReview`, and `fpReview`. Key readiness rows and agent criteria by `id`, never by list position or count; optional criteria may appear. Compare status strings case-insensitively, and treat an absent row-level `stale` field as delegated to its owning result rather than as `false`.

`readiness.cooldownAppliesToProblem`, viewer permissions, token costs, contest/refund controls, and similar fields describe scheduling or capability, not artifact quality. If one alone delays an otherwise valid run, make no artifact edit; return `NEEDS_FRESH_EVIDENCE` with the exact external wait condition.

Bind `Checks.json` to the fingerprint using every available signal:

- `dynamicChecks._problemLastDraftEditedAt`;
- each precheck, scope, dynamic, orchestrator, agent, false-positive, rebuild, and Harbor result's status, stale state, job identity, timestamps, and controlling output;
- test counts, filenames, prompt quotations, patch paths, and tree or artifact references embedded in outputs; bind large identity arrays by count plus a canonical digest and inspect individual names only for a mismatch or test-specific finding; and
- the recorded upload manifest or prior Stage-06 fingerprint.

Timestamps support but do not define dependencies. Override `stale: false` only for an input-specific contradiction in hashes, counts, identities, quoted content, paths, or Section 10; completion before `_problemLastDraftEditedAt` alone proves nothing.

Bind agent and false-positive conclusions through `agentCriteria`, `orchestratorReview.slots.agents`, `fpReview`, test totals and identities, prompt quotations, candidate base, and any referenced job identities. Separate raw `agent-runs/` material is secondary evidence and is required only when a repair depends on its candidate or trajectory details. Unbound evidence may explain history but cannot authorize repair or completion.

Read the readiness control vector before expensive branches:

1. If the export is the initial pending skeleton, return `NEEDS_FRESH_EVIDENCE` immediately.
2. If `scopeGate` is pending, in flight, not fresh, or `canRunDynamicChecks` is false while downstream work is pending, diagnose only scope; do not inspect agents, Docker, or downstream quality jobs. The capability flag is not itself a pass verdict.
3. If `canSubmit` and `canSubmitWithoutBypass` are true, `isBypassed` is false, and the nested controlling results agree, inspect only current warnings, caveats, explicit issues, lower bands, false-positive summaries, and unknown fields before returning `COMPLETE`.
4. Otherwise, route each nonpassing, pending, stale, contradictory, or unknown readiness criterion to its owning subtree and read only the additional root-cause siblings needed for one repair batch.

Treat a check as stale when marked stale or contradicted by the fingerprint. Relevant artifact edits make older results historical according to Section 10.

Never combine evidence across invalidated inputs; use the dependency map in Section 10.

If the binding is uncertain, return `NEEDS_FRESH_EVIDENCE` rather than guessing.

---

# 2. Read the entire structured export before editing

Section 1's ready-without-bypass fast path controls the depth of this section. Structurally parse the entire JSON, including nested results, evidence, counters, errors, stale markers, artifact references, and unknown fields. Semantically read each unique controlling result and every current failure, warning, caveat, issue, lower band, contradiction, changed output, and unknown field. Do not repeatedly reread duplicated passing prose or historical payloads. On later iterations, carry a disposition only for a fresh byte-identical subtree with unchanged inputs.

Deduplicate aliases by job identity and content. In the current schema, `scopeGate.current` and `scopeGate.verdictRun` may be the same run; `dynamicChecks.autoReview` and `orchestratorReview.slots.synthesis` may be the same job; readiness agent rows summarize `agentCriteria`. Read one canonical copy, then verify that its aliases agree. Treat any `rejectedIssues` collection as no-action history unless independent current evidence reproves the claim. Null `orchestratorReview.slots.gate` or `legacyAutoReview` is normal when the required band slots and synthesis are current.

Inventory every `prechecks` group, all `scopeGate` fields, every `dynamicChecks` job, `agentCriteria`, every populated `orchestratorReview` slot, `fpReview`, and all readiness criteria. On the fast path, deep-read and ledger only controlling values plus warnings, caveats, lower bands, contradictions, unknowns, and explicit issues. Otherwise, fully inspect the implicated owner branches and root-cause siblings. If an older export uses `validationResults` or `agentRunCriteria`, normalize those legacy aliases once to `prechecks` and `agentCriteria`; never merge old and new revisions.

Build one transient finding ledger with one row per distinct claim that needs disposition; aggregate clean passing owners on the fast path:

| Field | Record |
|---|---|
| Source and result | Exact JSON path or run, revision binding, status, verdict, stale state, and controlling boolean |
| Claim and authority | Exact claim, affected public behavior, and quoted task, repository, execution, or candidate evidence |
| Disposition and root | Class, normalized root cause, and duplicate, stale, or rejected relationship |
| Owner and action | Owning stage and artifact, bounded repair or no-action reason, and causal invalidation |

Finish the applicable ledger or safe delta reconciliation before editing. Defer unrelated new advice. A deterministic defect exposed by the repair or its sanity check—reference failure on a licensed oracle, patch failure, dishonest JUnit, or wrong test selection—belongs in the same batch under its owner.

---

# 3. Resolve evidence and contradictions by root cause

Collapse duplicate symptoms by public behavior and owner. One root cause receives one repair, not several differently worded edits from several checks.

Resolve contradictory findings through this order:

1. the explicit current public task, including every stated allowance;
2. a named governing public authority where the task is silent;
3. clear maintained repository convention at the affected public seam where the task and authority are silent;
4. actual assertions, executions, and deterministic candidate/reference evidence;
5. the author's intended product outcome, used only to choose whether and how to repair the public contract; and
6. reviewer suggestions or preferences.

Private intent cannot retroactively license a hidden requirement against the current task. A majority of models does not make a behavioral claim true. The reference solution is evidence, not authority. Security preference, elegance, ease of testing, or one candidate's design cannot narrow flexibility or add a requirement.

Use four dispositions:

| Class | Rule |
|---|---|
| Blocking defect | Repair a failed mandatory gate or demonstrated artifact, regression, fairness, flakiness, environment, verifier, false-positive, or artifact-caused solvability defect. |
| Substantiated improvement | Repair a nonblocking claim only when a plausible survivor, uncovered explicit promise, trajectory-proved ambiguity, or repository-authoritative incompatibility demonstrates a current defect. |
| Advisory hypothesis | A suggestion, soft target, lower band, warning, or proposed edge is no-action until it independently meets the substantiated-evidence rule. |
| Invalid, stale, or external | Reject unsupported preferences, absent quotations, unlicensed requirements, unproved dissent, and stale evidence; rerun transient API or service failures without rewriting artifacts. |

---

# 4. Route each repair to its owning stage

Use the narrowest legitimate owner:

| Finding | Owning rules |
|---|---|
| Repository eligibility, prior art, genuine plagiarism or duplicate | Stage 00 |
| Title, category, public scope, ambiguity, indispensable public interface shape, prose | Stage 01 |
| Test fairness, coverage, fixtures, identities, selection, harness, JUnit, flakiness caused by tests | Stage 02 |
| Reference behavior, integration, regressions, production quality | Stage 03 |
| Patch syntax, ownership, fidelity, application, tree reconstruction | Stage 04 |
| Docker build, dependency closure, offline runtime, permissions, source loading | Stage 05 |

Auto Review and Task Quality findings may span artifacts; split them only after finding the causal owner. An agent-run failure is evidence, not an owner.

When a public surface is genuinely new and hidden tests must compile against a particular exported name, receiver, field, argument, or return shape that the repository cannot supply, Stage 01 may state that indispensable interface shape. Do not expose private helpers, test names, file locations, implementation algorithms, or exact error prose.

Regenerate affected patches from owner source using Stage-04 ownership and export invariants. Stage 06 controls the targeted repair proof; do not repeat Stage 04's full clean terminal proof unless the current defect invalidated it. Never hand-edit a derived patch because it is quicker.

---

# 5. Adjudicate the validation and quality checks

Use each check's current explicit status and details. The descriptions below define the response, not a reason to invent work.

## Repository and plagiarism

- Use the current fresh `scopeGate` result as the site-owned upstream eligibility, prior-art, and duplicate refresh. A real scope or repository failure returns to Stage 00. Do not repeat the same GitHub search locally merely to confirm a fresh passing gate.
- A GitHub API rate limit is external, not an artifact defect. Rerun only when readiness leaves the owning precheck pending or blocking; when `readiness.canSubmitWithoutBypass` is already true, retain the warning and do nothing.
- When plagiarism or scope is nonpassing, stale, unresolved, or contradictory, read every implicated older match and compare the core behavior, affected seam, and required engineering. Do not reword a duplicate to evade similarity. A confirmed duplicate returns `BLOCKED`; a materially different task records the distinction.

## Description and category

- Repair hard length, category, character, URL, readability, or self-containment failures under Stage 01 while preserving every load-bearing promise. Soft targets and formatting warnings need independent evidence.
- Keep natural maintainer prose. Remove only the named non-load-bearing problem; do not trade completeness for brevity.

After a wording edit, remap every changed sentence to its tests. Confirm that trimming did not make a requirement undiscoverable and clarification did not create a new untested obligation.

## Patch and filename checks

- Invalid diff syntax, missing headers or hunks, wrong executable intent, path ownership, or application failure returns to Stage 02 or Stage 04 as appropriate. Re-export; do not patch the patch.
- A predictable new test path or forbidden authoring marker requires a repository-native renamed path with a short stable distinguishing suffix, plus exact harness and identity updates. Do not change behavior merely to rename it.
- A solution-patch format failure returns to Stage 04.

## Docker and Python execution guidance

- Distinguish Dockerfile validation, Environment Quality, Verify Solution's offline/non-root sub-gates, readiness `rebuildSafe`, and readiness `harborSafe`; one does not silently stand in for another.
- If the required gates pass or warn nonblockingly and no controlling offline/non-root sub-gate fails, make no Docker edit or rebuild. A false `offlineUidPassed` or equivalent is blocking despite an outer `PASS`; reproduce only that route and assign its owner from evidence. Repair Docker only when the image or dependency closure owns the failure.
- For the Python editable-install or documented-invocation check, prefer the repository-supported editable or live-source route. If current rules instead require a documented invocation, state only the exact user-facing repository-native command needed; do not turn the issue into grader instructions.

## Verify Tests, Verify Solution, and Flakiness

- Verify Tests must truthfully establish the clean baseline and feature-red authored suite. Its expected `newTestsPassed` value on the clean base may be false; interpret each named boolean by that job's contract rather than requiring every boolean to be true. Diagnose test selection, JUnit, patch application, or environment separately.
- Verify Solution must establish the baseline and authored suite after the reference, including current Harbor-oracle and offline/non-root controls when present. A failure belongs to Stage 03 unless patch, harness, dependency, or environment evidence proves another owner.
- Use the explicit verdict and every controlling boolean. A false `offlineUidPassed` or equivalent overrides outer `PASS`; warnings remain advisory when the gate is true or officially not applicable. Read details before assigning the owner.
- For a flakiness failure, isolate the changing identity and causal source. Run only the smallest focused repeat needed to repair it. Do not manually reproduce the site's full repetition matrix by default.

## Task, solution, description, and Auto Review quality

- Repair every failed mandatory criterion and every current Auto Review revision request grounded in evidence. Deduplicate quality comments against fairness, completeness, validation, and agent findings.
- Use `orchestratorReview.slots.description`, `.tests`, and `.solution` for the three bands and `.synthesis` for the final outcome. The agents slot is diagnostic, not a fourth member of `3/3/3`. When `dynamicChecks.autoReview` has the same job identity as synthesis, read it once and verify equality.
- On the first revision-matched Auto Review, before human review and before spending on an agent cohort when ordering is controllable, aim for `3/3/3`. Read every lower-band reason and include every substantiated description, test, or solution repair in one cleanup batch.
- A lower band licenses no speculative work. The cleanup must not change intended public behavior, remove load-bearing guidance, invent requirements or tests, weaken a fair oracle, prescribe implementation, or pad the solution. Verify only the changed-artifact delta, then rerun Auto Review once.
- `approved` remains the hard gate. After that cleanup, a lower band is nonblocking only when each remaining reason has an evidence-backed advisory, invalid, or fairness-preserving no-action disposition. Never rerun unchanged bytes or make a second score-only repair for the same revision history.
- Preserve every strong behavior, test, and production design that the checks affirm.

---

# 6. Settle Verifier Completeness and fairness without cycling

Adjudicate Verifier Completeness only when its result is current for the bound revision. A fresh completed `INCOMPLETE` verdict is a semantic result: evaluate every demonstrated gap and accepted patch-validation fact. A stale `INCOMPLETE` result is historical and neither blocks readiness nor licenses an edit; do not rerun it merely because its old verdict exists. If readiness says a required current result is pending, return `NEEDS_FRESH_EVIDENCE` and let the site run it.

If the export omits a large proposed-patch blob, use the retained gap, mutant, and validation evidence for adjudication. Require the exact missing material only when a repair actually depends on bytes that cannot be reconstructed safely. Never guess or blindly apply a proposal.

Use one licensed-probe standard for completeness and false-positive claims. The behavior must be task-stated, unambiguously repository-maintained, or authority-fixed; a plausible wrong implementation must survive current coverage; and the smallest same-revision public deterministic probe must reject it while a control excludes harness or environment failure. Every permitted implementation and the reference must pass after any separate Stage-03 repair. Never encode private structure, incidental prose, or reference-only policy.

Prefer strengthening one existing identity. A new-task oracle must be feature-red on the pristine base. A base-green retained-behavior probe is diagnostic and may ship in `base` only by selecting an already-existing repository regression identity; otherwise create the smallest fair task-coupled red oracle or return the exact coverage blocker. Do not chase theoretical completeness or unproved suggestions.

Any accepted completeness repair changes `test.patch` and invalidates dependent test, solution, fairness, quality, agent, and false-positive evidence. Batch all demonstrated gaps once, run only Section 9's targeted sanity, and return to the site.

For all current unfair leaves, decide in one pass:

1. Is the expectation explicitly promised?
2. Is it unambiguously discoverable at the affected repository seam?
3. Does the description deliberately allow more than one outcome?
4. Is the pinned result behavior, error form, timing, order, type, or representation stronger than its authority?

If a choice is not essential, relax or remove the assertion. If it is essential and cannot be discovered, add the shortest natural public-behavior clarification. If the contract allows alternatives, every allowed alternative must pass.

After finding one unfair policy choice, inspect every current test that relies on the same policy once. Repair the whole semantic family in the same batch. Do not widen the audit into unrelated edge cases.

This is the fixed point: choose the authorized public behavior, state only indispensable nondiscoverable parts, test public effects, accept every intentional alternative, repair every sibling using the same unfair policy once, and stop when no demonstrated survivor or unfair sibling remains. Never add speculative tests and then expand the description to legalize them.

---

# 7. Diagnose agent runs by cause, not totals

Read `agentCriteria` and the readiness agent rows first, using the live criterion descriptions and thresholds rather than copied constants. Cross-check `orchestratorReview.slots.agents` when populated. If `allPassing` is true, the readiness rows agree, and the current false-positive review is final and passing, those embedded results are sufficient for completion; do not require a separate raw cohort export or independently replay its analysis.

Open raw same-revision run material only when an agent criterion is nonpassing or contradictory, a zero-solver or excessive-solvability repair needs causal evidence, or a current false-positive finding needs a specific candidate diff or trajectory. Start with affected run IDs, relevant passers, and the closest summarized failure per causal cluster; expand to every compact evaluation only when the orchestrator summary is missing or contradictory. Skip duplicate trajectories with the same proved cause. Record identity, outcome, earliest cause, cluster, authority, environment, approach, evidence, and effective production work excluding tests, generated output, comments, dead code, and unrelated churn.

If Verifier Completeness, Verify Tests, harness integrity, Environment Quality, or a controlling offline/non-root sub-gate already makes the cohort ineligible and a repair will stale it, inspect only enough run evidence to diagnose that blocker. If the necessary same-revision raw evidence is absent, return `NEEDS_FRESH_EVIDENCE` rather than inferring a hint or scope change from aggregate counts.

Group failures by public invariant rather than testcase name. Many leaves caused by one missing state transition are one cluster. Rank near-solutions by semantic completeness, not raw pass count.

## When no agent solves the task

Use this order:

1. Remove environment, dependency, patch, harness, collection, and reporter failures from difficulty evidence and repair their actual owner.
2. Relax unsupported or overconstrained test choices and resolve genuinely ambiguous readings.
3. Compare the closest independent implementations. If they choose incompatible but reasonable public interfaces or outcomes, state the smallest indispensable public shape or behavior.
4. Clarify a shared missed invariant only when trajectories prove the wording ambiguous, buried, or reasonably misread. Hint the observable invariant, never implementation or a hidden leaf; a clear discoverable clause is ordinary difficulty.
5. Reduce scope only when trajectories prove separable peripheral breadth blocks every credible path. Remove the minimal set from description, tests, and solution together while preserving the central invariant and assignment bar. If no artifact cause is demonstrated, return `BLOCKED`; never rerun unchanged agents merely to seek a pass.
6. Ignore isolated ordinary coding mistakes when the contract, tests, and stronger runs show a clear fair path.

Choose one repair class per cluster. Never expose hidden names, files, helpers, algorithms, or reference clues; weaken a fair oracle to green a candidate; or add tests for zero-solvability unless they replace an unfair or ambiguous oracle.

Before returning a repaired zero-solver revision, compare the root-cause map with the closest independent approaches. One credible path must have no known artifact-caused ambiguity, unfair oracle, infrastructure blocker, or peripheral-scope obstacle; batch all such blockers now. This is only a forecast. Stop after the repair and let the next site revision produce its ordinary fresh cohort.

One genuine solver is necessary but never sufficient by itself: it counts only after the current pass-rate, fairness, long-horizon, cheating, environment, and false-positive gates pass. Do not optimize for more solvers. Any artifact change makes prior runs historical; only the next ordinary site cohort can establish current solvability.

## When agents solve too easily or successful work is too small

Only candidates accepted as genuine by the current final `fpReview`, or classified `GENUINE_PASS` while resolving a current contradiction under Section 8, count toward difficulty or effective effort; omissions, verifier exploits, cheating, and environment accidents do not.

For genuine passes, compare live difficulty and long-horizon criteria with effective production work, excluding tests, generated content, comments, blanks, dead code, mechanical churn, unrelated refactors, and padding. Compare materially shorter solutions with the reference to distinguish legitimate repository reuse from a missing oracle for an existing central promise.

When pass rate exceeds the live limit, strengthen only a demonstrated surviving central promise. When successful work misses a long-horizon gate, restore behavior only when repository or product authority proves a central omission. Never add traps, peripheral scope, prescriptions, redundant tests, or padding to manipulate rate or effort.

If the genuine repository-native task remains below the current Olympus bar and meeting it would require padding or separable scope, return the exact Stage-00 idea or current-submission-type blocker rather than inflating the problem.

---

# 8. Audit passing candidates for false positives

Use `fpReview` as the controlling false-positive result. It is current only when it binds to the current eligible passes, `hasEligiblePasses` and `hasMinimumRunCohort` are true, `workingRunCount` meets `minWorkingRuns`, `passesChangedSinceCheck` is false, and the review has a final official outcome. `canRun: true` alone is not evidence that a review ran.

When `passed` is true and each applicable `resultSummary[].finalSignal` or official equivalent classifies the passing candidate as genuine, `passed_with_warnings` is an acceptable final state. Read the final adjudication, not only individual judge signals. A dissenting judge, raw discriminator suspicion, or readiness `warn` is a retained caveat unless the final result confirms a fair functional false positive. If eligible passes exist but the review is missing, stale, or changed, return `NEEDS_FRESH_EVIDENCE`; never reproduce the panel or rerun candidates locally.

Only when the current final review confirms or leaves unresolved a concrete functional false-positive claim does repair analysis begin. Use `resultSummary` first; open raw candidate evidence only when it omits information indispensable to the repair. Treat the implicated passing candidate as a realistic adversarial mutation and scope the audit to the claimed clause and candidate-specific branches. Start from the frozen Stage-02 promise map rather than rebuilding settled coverage. Split each implicated externally observable clause into its atomic predicate, public surface, trigger or state, and required result or failure identity. Map it to:

- one direct effective authored test;
- authoritative selected baseline coverage; or
- a recorded reason it is ordinary repository behavior rather than an independent task promise.

Coverage does not compose automatically. Require one invocation of a conjunction only when the description expressly couples it or a passer disproves assumed composition. Testing each half elsewhere is insufficient for an expressly coupled promise, but independent promises never imply a Cartesian product. Equivalent surfaces may share one representative only when authority establishes equivalence and no candidate branch contradicts it.

Compare the implicated candidate's production diff and design with the reference at uncovered explicit branches. Inspect candidate-specific asymmetry across entrypoints, lifecycle phases, operation order, outcomes, termination, cancellation, mutations, sync/async, adapter/core, or composed errors only when the public clause spans that distinction. Never create a speculative cross-product.

A false-positive probe must satisfy the licensed-probe standard in Section 6 and fail the candidate for the exact asserted violation.

Classify each report as:

- `CONFIRMED_FALSE_POSITIVE`;
- `GENUINE_PASS`;
- `INCONCLUSIVE_CAVEAT`; or
- `UNFAIR_PROBE`.

For a confirmed false positive, strengthen one existing identity when practical or add one smallest behavioral probe for the distinct surviving violation. Batch all distinct confirmed gaps in the current final report before one test-patch update. Mark all dependent evidence stale and require a new ordinary site cohort and false-positive adjudication.

A dissenting judge, medium-confidence suspicion, unreviewed run, or `warn` status without a reproducible explicit-clause violation is not automatically a defect. Record the caveat and preserve the task.

---

# 9. Make one repair batch and verify only its delta

Do not edit until the revision gate and applicable finding ledger are complete. Require agent clustering and false-positive adjudication only when the cohort-validity gate says that evidence can survive the planned repair.

Order one dependency-aware repair batch:

1. repository or public-contract decision;
2. natural description or category corrections;
3. test, fixture, identity, and harness corrections;
4. reference-solution corrections;
5. faithful patch regeneration and integrity;
6. Docker correction only when a real Docker or environment defect requires it.

Preserve every unaffected valid behavior, discriminator, regression identity, repository convention, and solution property. Prefer repairing one existing oracle over increasing identity count. Do not reopen unrelated artifacts.

Run only the proportional local work below:

| Changed artifact | Ordinary Stage-06 local sanity |
|---|---|
| Wording or category only | ASCII or current character rule, word count, URL, formatting, changed-sentence/test map, and exact diff review |
| Test assertion or fixture | Patch application plus either the new task behavior red on pristine base and green on reference, or an already-existing selected regression identity green on pristine base/reference and red on the demonstrated survivor; current `fpReview` evidence may establish survivor-red without local candidate reconstruction |
| Harness | Exact affected mode once, output publication, and truthful JUnit parsing |
| Solution | Reported failing identity or public probe plus the nearest relevant native regression |
| Patch export only | Apply, ownership, required composition, and tree identity checks |
| Flakiness | Smallest focused repeat that exercises the observed nondeterminism |
| Docker or environment | One rebuild and the exact failing route, only after a current real Docker, Environment Quality, controlling offline/non-root, `rebuildSafe`, or `harborSafe` failure |
| External warning | No artifact work |

Do not run full Docker, Harbor, flake, repository, agent, or repeated-audit matrices without a causal failure, and never rebuild Docker for wording. Local work only prevents a structurally broken upload; the site reruns the checks.

---

# 10. Invalidate proportionally and return to the site

Use site-provided stale flags together with the stricter Stage-06 revision and input binding. A fresh site flag does not override a demonstrated input contradiction, and timestamp order alone does not invalidate an unaffected job. Anticipate at least these causal invalidations:

| Changed input | Normally invalidated evidence |
|---|---|
| Cosmetic title, category, or prose-only `meta.md` edit | Description Quality, formatting/length/category/plagiarism as applicable, Auto Review description assessment, and any site job or cohort whose recorded input bytes no longer bind |
| Behavioral scope, contract, or public-interface `meta.md` edit | Problem Description & Tests alignment/quality, Description Quality, Verifier Completeness, Fairness, Task Quality, Solution Quality, Auto Review, test and solution adequacy, cross-run interpretation, all clause-to-oracle and false-positive conclusions, and all agent conclusions |
| Test-owned source, harness, or `test.patch` | Problem Description & Tests validation and AI checks, coverage-dependent Description Quality findings, Verifier Completeness, Verify Tests, Verify Solution, Fairness, Flakiness, Task Quality, Solution Quality, Auto Review, all candidate passes, and false-positive evidence |
| Solution-owned source or `solution.patch` | Solution Patch validation, Verify Solution, with-solution Flakiness evidence, Solution Quality, Auto Review solution assessment, reference comparisons, Verifier Completeness proof that used the old reference, and false-positive evidence using that reference |
| Dockerfile or environment closure | Docker validation, Environment Quality, and every Verify Tests, Verify Solution, Flakiness, or cohort environment conclusion whose execution used that image or closure |
| Base commit | Everything; return `BLOCKED` rather than silently repin |
| Transient ledger or wording-only evidence record | No behavioral check |

`readiness` is derived state. Recompute its affected criteria after every artifact change rather than carrying forward `canSubmit`, `canSubmitWithoutBypass`, or an old criterion rollup. Apply the same rule to aliased orchestrator, scope, agent, false-positive, rebuild, and Harbor summaries.

After any artifact edit:

1. refreeze and re-export affected artifacts under their owning stages;
2. compute the new upload fingerprint;
3. list every old result that is now historical;
4. list the exact frozen bytes to upload or paste;
5. return `READY_FOR_SITE_RERUN` now and let the site execute its current dependency order, without running agents locally, requesting an unchanged extra cohort, executing site actions, or beginning another cycle.

If the site requires a full rerun rather than selective checks, recommend a full rerun of the current revision there. Never use old results to fill missing current cells.

Use these anti-cycle rules without exception:

- one revision, one evidence read or delta reconciliation, one root-cause map, one repair batch, one targeted sanity pass, then stop;
- do not change bytes for an advisory or score twice; decide behavior before tests or prose, never weaken a fair oracle, and never expand a suite to cure excessive breadth;
- never run agents or cohorts locally; inspect the matching export once, make the evidenced repair, and let the next site revision produce fresh runs. Do not run local Docker, matrices, or whole-task solves without the corresponding current failure; and
- do not act twice on a finding without reproving it or claim `COMPLETE` from mixed or stale evidence.

---

# 11. Return

Return one terminal outcome with:

1. **Revision and next upload:** fingerprints, artifact digests and sizes, Base Commit, evidence freshness, causal invalidation, and exact paste or upload set.
2. **Check disposition:** every current nonclean claim and controlling value, with class, authority, root cause, action or no-action reason, and duplicate or stale relationship; summarize clean owners without repeating their prose.
3. **Agent and false-positive evidence:** embedded criteria and final adjudication, plus only the clusters, candidate evidence, clause map, probes, and caveats actually needed for a nonpassing or contradictory result.
4. **Repairs and sanity:** changed files, owning rules, scope or behavior decisions, regenerated identities, preserved behavior, and only the targeted commands and results actually required.

For `COMPLETE`, identify every retained warning or caveat and why it is nonblocking. For `READY_FOR_SITE_RERUN`, stop after the upload set. For `NEEDS_FRESH_EVIDENCE`, name the exact missing or mismatched evidence. For `BLOCKED`, name the foundational defect and the smallest decision required.

Persist no Stage-06 ledger, normalized report, helper, downloaded candidate patch, probe, local image, container, cache, or proof directory unless the user explicitly asks to retain it. Keep the latest site-exported `Checks.json` and agent-run export only as supplied evidence; never edit them.
