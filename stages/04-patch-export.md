# Stage 04 — Patch Export and Integrity

> **Olympus update (Nov 2026) — read first.** Skill: `skills/olympus-patch-export/SKILL.md`; scripts
> `scripts/export_patches.sh`, `scripts/verify_patches.sh`.
>
> - Both patches together must stay **under 6 MB** (the editor refuses larger saves). Keep lockfiles, build output,
>   vendored deps and generated files out unless the repository commits them and the change requires them.
> - `test.sh` must be mode 100755 in `test.patch` (Windows exports lose it).
> - Prechecks regex-validate both patches as unified diffs (headers, hunk header, every hunk line starts with
>   space/`+`/`-`/`\`) and grade the test patch for: distinct base/new modes, exec bit, no solution code, no package
>   installs in test.sh, no malicious code, no irrelevant changes.


## Mission

Turn the frozen test-owned and solution-owned changes at one exact repository commit into two faithful patch artifacts:

- `test.patch`
- `solution.patch`

Own only those two patches and their patch-integrity evidence. Do not redesign tests, change harness behavior, alter implementation, or repair source content through patch text.

Stage 04 has one terminal completion gate. **COMPLETE** means the exact artifacts pass ownership, faithful export, integrity, structural reconstruction, composition, and semantic-evidence binding. **BLOCKED** means a required frozen input, ownership decision, faithful Git representation, or applicable evidence cannot be established.

Except for an authorized bounded repair to an earlier artifact under the rule below, create or modify only the two patch files. Keep proof trees, temporary indexes, logs, inventories, and reports disposable; do not add another persistent stage artifact.

## Inputs

Begin with:

- the repository at the full commit recorded in `Base Commit.txt`;
- the frozen test-owned change set from Stage 02;
- the frozen solution-owned change set from Stage 03;
- the complete frozen old/new path inventory for each owner, including both sides of every rename;
- the revision-bound semantic evidence returned by Stages 02 and 03; and
- any existing patch drafts.

Verify that the checkout, both frozen owner states, and every evidence record use the full commit in `Base Commit.txt`. Treat that saved pin, both frozen owner states, their inventories and content-and-mode identities, and their revision-bound evidence as authoritative starting inputs. An existing patch is rebuildable output, not authority.

Read the current official contributor Guide and live Submission Criteria before applying copied patch names, formats, ownership rules, or artifact requirements. The Guide governs fixed patch-artifact rules; live criteria govern current assignment-specific values and limits. Only an explicit newer official rule supersedes a fixed rule copied here.

Export or application may prove a concrete defect in an earlier artifact. When it does, pause patch work and repair only the affected Stage-00, Stage-01, Stage-02, or Stage-03 artifact under that stage's rules, preserve unaffected work, refreeze the corrected input, and repeat only the Stage-04 proof invalidated by the repair. Never redesign source merely to simplify a patch, conceal unexplained dirt, or repair source by hand-editing patch text. If the repair is not authorized or would replace the selected outcome, return the exact blocker.

Begin export only after both owner states and inventories are complete, path-disjoint except for any audited shared-text exception in Section 1, and unchanged since their semantic evidence. A provisional diff may support diagnosis, but it is not a candidate to hash. Freeze one coherent revision before export so repeated source edits do not create repeated artifact cycles.

## Required result

Stage 04 is **COMPLETE** when:

- both artifacts are nonempty unified Git diffs against the same exact pinned commit;
- each patch contains every change its owner supplied and nothing else;
- their complete old/new path sets are disjoint except for an audited shared textual path whose owner projections satisfy Section 1;
- every path, payload, mode, file type, and Git metadata record is faithful to the frozen source;
- the applied root-level `test.sh` exists and is executable;
- each patch independently reconstructs its frozen owner state on the pristine pin;
- applying `test.patch` then `solution.patch` succeeds cleanly and produces the intended combined Git tree; reverse order must also succeed for disjoint path sets and is recorded diagnostically for an audited shared textual path;
- the reconstructed trees bind exactly to the current Stage-02 and Stage-03 semantic evidence, or genuinely missing evidence is reproduced narrowly;
- neither patch contains unrelated work, residue, secrets, host-specific material, or authoring-only framing; and
- all final evidence names the exact current patch bytes, tree identities, and base commit.

Structural application alone does not prove semantic correctness. Bind the exact reconstructed trees to the revision-bound evidence already produced by Stages 02 and 03. Reproduce only evidence that cannot be bound, is stale, or contradicts the reconstructed state.

---

# 1. Freeze and assign ownership

Both change sets must begin at the same immutable full commit. Account for the complete delta: tracked modifications, untracked additions, deletions, renames, copies, mode changes, symlinks, submodule pointers, binary files, and required committed generated content.

Assign ownership by purpose rather than directory or extension:

| Artifact | Contains |
|---|---|
| `test.patch` | The root `test.sh`; authored new or contract-superseded modified tests; test-only fixtures, helpers, and oracles; minimal test registration, test-only configuration, or test dependency metadata; and the audited semantic-validation rule below. |
| `solution.patch` | Implementation source and necessary repository-owned integration, configuration, manifests, public documentation, and committed product-generated output; plus only the mechanically forced maintenance exception below. |
| Neither | Problem-authoring metadata, patch artifacts, reports, plans, proof output, caches, downloaded dependencies, external execution-environment definitions, or unrelated repository work. |

A pre-existing test, fixture, golden, or expected-output path may be solution-owned only when the contracted production change mechanically forces the smallest baseline-maintenance edit: normally committed output regenerated from an unchanged pre-existing input by the repository's normal workflow, or a compile-compatibility adaptation to an existing call, mock, or literal after a required public interface or type change. Preserve the identity and every unrelated assertion; add no independent feature case or oracle. The authored oracle, `test.sh`, test-only configuration, and new feature fixtures are always test-owned and may never be weakened by the solution.

A pre-existing positive or negative test, fixture, snapshot, or golden may be changed, replaced, renamed, or removed in `test.patch` only when the fixed public contract directly supersedes its expected public outcome. Make the smallest semantic change and preserve the identity, every unrelated assertion, and every nearby regression guarantee that remains valid. A meaningfully modified identity may count as authored fail-to-pass coverage only when Stage 02 selected it through `new` and proved it feature-red on the pristine pin for the superseded expectation; a removed identity never counts. Record the old expectation and the exact contract basis. Deletion merely to make an implementation pass is forbidden.

These are audited rules, not permission to move ordinary regression maintenance between owners. New and contract-superseded semantic coverage stays test-owned; mechanically forced existing-baseline adaptation that adds no task oracle stays solution-owned. If purpose remains ambiguous, pause and resolve it under Stages 02 and 03 before export.

Production behavior supplied as test-owned is a source-ownership conflict. Prefer each repository path to have one owner. A textual path may appear in both inventories only when maintained repository layout makes separation unnatural, the exact test and solution regions are non-overlapping and semantically separable, neither patch changes the path's type or mode, each owner projection independently reconstructs from the pin, and applying `test.patch` then `solution.patch` produces the exact intended combined blob without rescue. Attempt and record reverse order as a diagnostic; it is a hard requirement when the path sets are disjoint, not for an otherwise valid audited shared path. Inline tests and one shared manifest are typical candidates; binary content, overlapping changed bytes, coupled hunks, or ambiguous ownership are not. Record the path, regions, and reason for every use of this exception.

For overlap checks, include every old and new repository path named by each operation. A deletion owns its old path; a rename owns both names; a copy owns its new name and must account for its source relationship. Compare paths as exact repository-relative byte strings, not display-normalized names.

Reconcile each inventory with its complete frozen delta before export. Every exclusive intended path must appear exactly once; every approved shared textual path must appear in both inventories with exact owner projections; and every observed change must have one supplied purpose. Do not select around unexplained dirt. Record the base tree identity and independently construct the intended test-only, solution-only, and combined tree identities from the frozen owner states; these are the targets the exported patches must reconstruct.

---

# 2. Export faithful Git diffs

Generate each artifact through Git against the full pinned commit and from that owner's exact path inventory. Never textually split an already-exported combined diff.

Prefer a disposable `GIT_INDEX_FILE` so export cannot alter the repository's real index. Initialize the temporary index with `git read-tree <full-pin>`, materialize only the owner's frozen changes into it, and inspect its NUL-delimited name-status inventory before export. Account explicitly for additions, deletions, modes, symlinks, submodules, binaries, and both names of renames or copies. If a separate owner-only worktree is used instead, prove it begins at the same clean pin and contains no foreign change.

Export the staged comparison with Git's binary and full-index representation, external diff and text conversion disabled, submodule changes included, color disabled, and a fixed rename policy. A deterministic basis is `git diff --cached --binary --full-index --no-ext-diff --no-textconv --no-color --ignore-submodules=none --submodule=short --no-renames <full-pin>`. Retain rename or copy detection only when that metadata is itself material; whichever policy is chosen must reconstruct the same intended tree and be used consistently for the complete artifact.

A plain working-tree diff that silently omits untracked files is not an acceptable export. Nor is a pathspec built from newline-delimited or display-quoted names when repository paths may contain whitespace, control characters, or non-ASCII bytes; use NUL-safe Git plumbing for inventories and staging.

Patch text is not an authoring surface. Never hand-repair headers, paths, blob identities, modes, hunks, context, binary sections, or newline markers. Never splice old sections or concatenate edited fragments. Correct the export setup, or receive corrected frozen source input, then regenerate the whole affected patch.

Preserve source bytes and Git metadata. Do not normalize Unicode, encoding, line endings, modes, symlinks, file type, or binary content for appearance. A valid unusual Git representation is acceptable when it reconstructs the exact intended tree.

Export each final artifact once from its frozen owner state. Its independent reconstruction in Section 4 is the decisive fidelity proof; a second export from the same machinery adds no independent assurance. Compute the stable content digest only after the artifact passes that proof and no source or patch edit remains.

---

# 3. Inspect integrity and hygiene

Read both patches completely, not only their statistics or file lists. Derive their old/new path inventories with Git-aware, NUL-safe parsing rather than line-oriented parsing of human display output.

Confirm that each artifact:

- contains only complete, parseable Git diff content;
- uses safe repository-relative old and new paths, with `/dev/null` appearing only as Git's addition or deletion sentinel;
- cannot escape the repository through absolute paths, traversal, misleading normalization, or malformed quoting;
- encodes additions, modifications, deletions, modes, symlinks, submodules, binary data, and end-of-file state correctly where applicable;
- uses full pre-image and post-image identities wherever Git emits them and truthful canonical metadata-only records for changes such as a pure mode update;
- has complete hunks whose declared ranges match their bodies;
- preserves the intended executable mode of `test.sh` and introduces no accidental mode change;
- contains no conflict marker, reject, patch-of-a-patch content, truncation, wrapping, or export-created encoding, line-ending, whitespace, or whole-file churn; and
- names exactly its frozen owner inventory and, for an approved shared textual path, changes only its recorded owner projection.

Use Git's parser and whitespace checks where applicable. Manual inspection complements those checks for intent and leakage; it does not replace reconstruction.

Read every changed region for unrelated formatting, copied or vendored material without assigned repository purpose, local build output, debug code, temporary instrumentation, stale scaffolding, unexpected deletion, or foreign work. A syntax-valid patch can still contain the wrong content.

Neither artifact may include problem-authoring files, patch artifacts, credentials, private keys, absolute host paths, caches, downloaded dependencies, local compiled output, coverage or JUnit results, logs, editor residue, proof machinery, or another task's changes. Repository-required committed generated or vendored content follows Section 1 ownership. New repository content should read as ordinary maintained project work rather than describe an authoring process or private validation setup. Judge suspicious vocabulary in context so unchanged diff context and legitimate project terminology remain intact.

Do not reopen settled source design merely because a different valid patch presentation exists. File order, rename representation, quoting, or binary encoding is acceptable when Git parses it and the artifact reconstructs the exact frozen tree. Conversely, attractive formatting cannot excuse a tree mismatch.

---

# 4. Prove reconstruction and composition

Use one disposable proof root created with `mktemp -d`. Retain and validate its exact absolute path, register cleanup only for that captured task-specific directory, and never clean a parent, unresolved variable, glob, repository root, or home directory. Do not leave registered worktrees, temporary indexes, reject files, XML, logs, or other proof residue.

Within that proof root, use a pristine repository object store at the exact full pin and a separate temporary index for each state. Initialize every index independently with `git read-tree <full-pin>` and verify its base tree identity. Apply with an index-aware form such as `git apply --cached --check` followed by `git apply --cached`, then derive the result with `git write-tree`; this keeps an unrelated working tree from influencing the proof. A clean checkout with `git apply --index` is also valid when both its index and worktree are independently reset to the pin before use. If any prerequisite is uncertain, discard that proof state and recreate it.

Using Git's normal apply machinery without three-way rescue or manual intervention, prove all of the following:

1. Applying `test.patch` alone succeeds on the pristine pin and `git write-tree` equals the independently constructed intended test-only tree.
2. Applying `solution.patch` alone succeeds on the pristine pin and `git write-tree` equals the independently constructed intended solution-only tree.
3. Applying `test.patch` and then `solution.patch` succeeds and equals the independently constructed intended combined tree.
4. When the path sets are disjoint, applying `solution.patch` and then `test.patch` succeeds and equals that same combined tree. For an audited shared textual path, attempt and record this reverse order diagnostically; a reverse-context failure does not override exact owner projections and a clean official-order combined tree.

The reverse composition order is a cheap structural independence check. It is required for disjoint artifacts and diagnostic for an audited shared textual path; it does not replace semantic evidence.

For every state, also verify the exact path inventory, modes, symlinks, submodule entries, binary blobs, deletions, and absence of unmerged entries or unexpected Git-visible residue. Tree identity is the primary byte-and-metadata equality proof; these inventory checks make ownership and diagnostics explicit.

If either independent state differs, the owning patch is unfaithful. If the official combined state differs, or reverse order fails for disjoint path sets, the owner inventories or changes are not structurally independent. A reverse-order failure limited to an audited shared path remains diagnostic and must be explained. Resolve every blocking defect under the owning section or earlier stage, regenerate only the affected artifact, and repeat only invalidated reconstruction evidence.

---

# 5. Bind semantic evidence to the reconstructed trees

Stage 04 does not routinely repeat the semantic work already completed by Stages 02 and 03. Bind it instead.

Bind each tree only to evidence that could have exercised it:

- the test-only tree maps to the final Stage-02 pristine `base` and `new` evidence, including its exact test-owned bytes and modes, authored identity inventory, and harness commands;
- the solution-only tree maps only to applicable Stage-03 production-native build, static, regression, and independence evidence; and
- the combined tree maps to the final Stage-03 execution of the Stage-02 behavior with the exact solution-owned bytes and modes present.

Record the mapping from each prior evidence item to the reconstructed tree identity. Evidence remains reusable only when every input that could affect its claim is unchanged: base commit, relevant source bytes and modes, selected tests, harness semantics, command, and material execution assumptions. A renamed report, reformatted summary, or newly computed patch digest does not by itself invalidate semantic evidence.

Run no semantic command merely to recreate a newer timestamp. Reproduce only the smallest missing or invalidated result when:

- prior evidence cannot be mapped to the reconstructed tree;
- its recorded bytes, command, scope, or outcome are incomplete;
- source changed after it was recorded;
- reconstruction reveals a mode, path, or content difference; or
- two current evidence items contradict one another.

Choose the narrowest repository-native command or harness mode that resolves the exact gap. A patch-only change that reconstructs the same Git tree requires structural reproof and a new patch digest, not another semantic run. A source correction follows the owning earlier stage and invalidates only evidence affected by that correction.

Do not infer a missing result from structural success, a neighboring test, or a reference implementation. If required semantic evidence cannot be bound or reproduced in the available repository-native environment, return the exact blocker.

---

# 6. Freeze final patch evidence

After both patches reconstruct the intended trees and their semantic evidence is bound, freeze their exact bytes. Record for each artifact its SHA-256 digest, byte size, path inventory, and reconstructed tree identity together with the shared full pin and combined tree identity.

Any patch-byte edit invalidates that artifact's digest and its application and composition records. Any owner-source edit invalidates the owning artifact, its tree identity, and affected semantic binding. A base change invalidates both. Regenerate from the corrected frozen source; never patch the patch.

Confirm once that the recorded digests identify the already inspected and reconstructed bytes and that every evidence mapping remains current. Do not repeat a clean inspection, reconstruction, or semantic command unless artifact bytes, source state, or an evidence mapping changed. If that consistency check exposes a concrete defect, repair it through the owning section or earlier stage and repeat only the invalidated proof once; otherwise stop.

Remove the disposable proof root and verify that no proof worktree, temporary index, reject, report, or generated residue remains. The repository's real index and unrelated working state must be unchanged.

---

## Return

Return **COMPLETE** with:

1. The exact final `test.patch` and `solution.patch`, their SHA-256 digests, and byte sizes.
2. The exact full pinned commit and base tree identity.
3. Each artifact's complete old/new path inventory and semantic roles, the ordinary empty-intersection result, and the exact regions and reconstruction result for every audited shared textual path.
4. The intended and reconstructed test-only, solution-only, and combined tree identities.
5. Independent-application and official composition-order results, plus the required disjoint-path or diagnostic shared-path reverse-order result.
6. The `test.sh` executable result and the integrity, source-fidelity, hygiene, and residue results.
7. The exact Stage-02 and Stage-03 semantic-evidence mappings, plus any narrow result that genuinely had to be reproduced.
8. Any bounded earlier-stage repair made, why it was necessary, and which evidence was repeated.

Persist no summary, plan, readiness, manifest, audit, XML, or proof file. If blocked, return **BLOCKED** with every blocker, its affected artifact or path, the failed requirement, and the exact input or authority needed to resolve it.
