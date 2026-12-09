# Stage 05 — Docker and Offline Environment

> **Olympus update (Nov 2026) — read first.** Skill: `skills/olympus-docker/SKILL.md`; templates `templates/docker/`.
>
> - The Dockerfile-guidelines precheck grades: accepted base image, `/app` workdir, dependency installation, no
>   reinstalling preinstalled tools, no test execution, **pinned package versions**, interactive shell entrypoint
>   (`CMD ["/bin/bash"]`), **model:1000 user setup**, safety.
> - "model:1000" means the image must work for the non-root runtime user uid 1000: the approved images end with
>   `chmod -R a+rwX /app <tool and cache homes>`. Still no `USER`/`ENTRYPOINT` lines.
> - Python: editable install, or the description documents the exact test invocation (separate precheck).
> - Readiness also requires **Rebuild-safe** (hermetic rebuild) and **Harbor rebuild-safe** (deep rebuild from clean
>   source + vendored deps): no reliance on mutable remote state at build beyond pinned, checksummed fetches.
> - Size build parallelism from available memory (one approved C++ image died OOM at `-j$(nproc)`).


## Mission

Create one small, repository-specific `Dockerfile` that builds from the exact pristine repository pin, provisions everything while build-time network is available, and leaves a complete environment for fresh offline, non-root runs from `/app`.

Own only the `Dockerfile` and its transient environment evidence. Do not repair source, tests, harness behavior, patches, or public requirements through the image.

Environment work may expose a concrete defect in an earlier artifact. When it does, pause Stage 05 and, when authorized, repair only the causal Stage-00, Stage-01, Stage-02, Stage-03, or Stage-04 artifact under that stage's rules. Refreeze and re-export as required, then repeat only the Stage-05 evidence invalidated by the changed input. Otherwise return the exact blocker. Never hide an earlier defect with image-only source changes, skipped validation, copied patches, or fabricated repository state.

Except for an authorized bounded repair to an earlier artifact under the rule above, create or modify only the final standalone `Dockerfile`. Persist no proof material.

## Inputs

Begin with:

- the complete repository at the full commit recorded in `Base Commit.txt`;
- its build context, including `.dockerignore` when present;
- manifests, locks, workspace files, wrappers, toolchain declarations, maintained contributor instructions, CI configuration, and repository-native build and test entry points;
- the frozen Stage-02 execution requirements, test-owned identity, canonical harness commands, fixtures, reporters, and generated prerequisites;
- the frozen Stage-03 environment record and solution-owned identity;
- the exact final `test.patch` and `solution.patch`, their digests, inventories, reconstructed tree identities, and saved pin returned by Stage 04;
- the supplied numeric non-root execution requirement, when one is fixed; and
- any existing Dockerfile.

Verify that the checkout, Stage-02 and Stage-03 records, Stage-04 artifacts, and all evidence use the full commit in `Base Commit.txt`. Recompute the dependency and runtime union from those exact inputs. An existing Dockerfile is rebuildable output, not authority.

Read the current official contributor Guide and live Submission Criteria before applying copied base-image, Dockerfile-frame, runtime-identity, or environment-proof requirements. The Guide governs fixed Dockerfile and environment rules; live criteria govern current assignment-specific values and limits. Only an explicit newer official rule supersedes a fixed rule copied here.

A previously verified Dockerfile from the same repository is useful precedent only after comparing its exact pin, required base image, build context, toolchain, offline fixtures, dependency closure, runtime identity, and source-loading route with the current inputs. Reuse matching proven instructions; do not rewrite them for appearance or assume they cover a changed dependency or command.

## Required result

Stage 05 has one terminal completion gate.

**COMPLETE** means:

- one image builds cleanly from a fresh checkout at the pristine saved pin, using the standalone Dockerfile as a build definition outside that repository context, with neither task patch applied;
- the required repository-ecosystem base image is used;
- `WORKDIR` is exactly `/app`, the complete context reaches it through literal `COPY . .`, and the final instruction is exactly `CMD ["/bin/bash"]`;
- no repository test case executes during image construction;
- every compiler, dependency, plugin, native library, runner, reporter, generator, and offline input required by the pristine, test-owned, or solution-owned state is available after the patch-free build;
- runtime needs no network, install, download, credential, host cache, host configuration, privileged service, or external service;
- the supplied runtime identity (uid 1000, user `model`) can use the required tools and materialize the supplied post-build source states in `/app`;
- current `/app` source remains authoritative over build-time caches, installed snapshots, generated output, and compiled artifacts;
- source, tests, fixtures, manifests, locks, executable intent, symlinks, and required Git metadata remain truthful and available;
- required provisioning fails loudly rather than leaving a partially usable image;
- one built image executes the test-only `base` and expected feature-red `new` states and the combined green `base` and `new` states once each, offline and non-root in fresh containers, with truthful JUnit consistent with the frozen identities; and
- the frozen local environment audit has no substantiated unresolved defect.

**BLOCKED** means a required saved input, base image, build context, dependency, tool, permission, source-loading route, or offline runtime capability cannot be established without violating these rules.

---

# 1. Derive the exact environment closure

Identify the repository-native build and test ecosystem, supported toolchain, package manager, workspace or module layout, committed dependency authority, native prerequisites, install hooks, generated inputs, and normal build and test paths. Inspect what the selected base image actually supplies. Do not choose an image only from a hosting-language label or copy packages from another repository's Dockerfile.

Trace every frozen runtime command through the pristine, test-owned, and solution-owned states. Include production, development, and test dependencies; plugins; compilers and linkers; reporters and converters; fixtures; subprocess tools; workspace siblings; native libraries; and lazily downloaded toolchains or artifacts. Inspect both patches for manifest, lock, workspace, package, plugin, toolchain, native-library, reporter, and generated-input changes.

Maintain a transient dependency-closure inventory in any clear form. For every post-build need, identify its consumer, pinned authority, build-time provisioning route, runtime location, non-root access requirement, and offline observation. Do not persist this inventory.

Read `.dockerignore` against the actual pinned tree. No tracked source, test, fixture, manifest, lock, generated input, executable tool, or build configuration consumed by the build, harness, or supplied post-build states may be missing from `/app`. When ordinary directory context omits a required tracked input, use an intact supported context route that still presents the clean checkout as the repository context; if none exists, return **BLOCKED**. Do not download, recreate, or fabricate omitted repository content, and do not restore irrelevant context-control files merely for byte-for-byte completeness.

Use a fresh clean checkout at the saved pin as the repository build context, including required Git metadata. Supply the standalone Dockerfile separately as the build definition so literal `COPY . .` cannot add it to `/app`. Exclude host-created dependency trees, build output, caches, task artifacts, credentials, and unrelated untracked residue. Repository-tracked vendor or generated content remains part of the pin.

Record the resolved immutable identity of the selected base image together with its prescribed Dockerfile reference. A mutable tag may remain required in the Dockerfile; the proof must still identify the exact base bytes it resolved.

---

# 2. Write the smallest complete Dockerfile

Use the required image matching the repository's governing build and test ecosystem:

| Ecosystem | Base image |
|---|---|
| Python | `public.ecr.aws/d3j8x8q7/olympus-base-python:latest` |
| TypeScript / JavaScript | `public.ecr.aws/d3j8x8q7/olympus-base-typescript:latest` |
| Go | `public.ecr.aws/d3j8x8q7/olympus-base-go:latest` |
| Rust | `public.ecr.aws/d3j8x8q7/olympus-base-rust:latest` |
| Java / JVM | `public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest` |
| C++ | `public.ecr.aws/d3j8x8q7/olympus-base-cpp:latest` |

For a repository with several languages, select the required base for its governing runtime and provision only the additional demonstrated toolchains. Do not choose from the repository's primary-language label alone.

Start from this frame and add only repository-required provisioning:

```dockerfile
FROM public.ecr.aws/d3j8x8q7/olympus-base-<ecosystem>:latest
WORKDIR /app
COPY . .
RUN <repository-specific provisioning>
CMD ["/bin/bash"]
```

Prefer one build stage. Use another only for a demonstrated provisioning need, and ensure the final stage retains the complete live `/app` source, toolchain, dependencies, and offline capabilities. Preliminary manifest copies may improve layer reuse, but literal `COPY . .` must still place the complete accepted context in `/app`. Apply required ownership changes after the final copy and last root-owned generated output.

The Dockerfile remains standalone and outside both source patches. Do not copy, apply, or reference either patch during image construction, clone another task-repository copy, import host caches or credentials, or depend on a file absent from the pristine pin.

Do not add `USER` or `ENTRYPOINT`; runtime identity and invocation are supplied externally. The runtime user is `model` with uid 1000: make `/app` and every tool/cache home the tests use writable for it (`chmod -R a+rwX ...` as the last root step), which is what the Dockerfile-guidelines "model:1000 user setup" item checks. Create or reuse a named account or home only when the pinned repository genuinely requires one. Use the supplied UID/GID when fixed; otherwise support the one representative numeric non-root identity selected for this stage without claiming arbitrary-identity compatibility. Add environment directives only for a demonstrated repository or toolchain need.

Never execute a repository test case during the build, directly or through lifecycle hooks, wrappers, fallback branches, or cache warming. Compile-only preparation is allowed only through a repository-native route that demonstrably executes no testcase. Provision test-scope dependencies through dependency-resolution and build-only commands, not a test-runner command disguised as preparation.

Keep comments only for non-obvious repository constraints. Remove template prose, authoring-process language, speculative packages, duplicate package managers, unrelated utilities, and copied setup that the current repository does not need.

---

# 3. Provision deterministically at build time

Use the repository's supported dependency route and committed lock, wrapper, checksum, or toolchain declaration when one exists. Do not rewrite tracked manifests or locks. Pin author-added package-manager tools to exact released versions and direct version-control sources to immutable commits. Use versioned standalone downloads and verify them when an authoritative checksum or signature exists. Any downloaded binary must match the target operating system and architecture.

Install every required production, development, test, workspace, plugin, reporter, native, and generated prerequisite while build-time network is available. Prevent package managers and toolchain selectors from attempting a lazy download later. Put shared executables and dependency state where the runtime identity can read and execute them without interactive setup.

The required dependency set is the union of the pristine pin, `test.patch`, and `solution.patch`, while the build uses only the pristine pin plus the Dockerfile. For a dependency introduced or activated by a patch, use one of these routes:

1. Provision it from an exact version already covered by the pristine committed lock or workspace.
2. Preprovision its exact pinned artifact into a runtime-accessible cache or tool location without changing tracked source.
3. Pause Stage 05 and remove or redesign the dependency under its owning earlier stage, then consume the refrozen and re-exported artifact.

If no route works, return **BLOCKED**. Never build from a patched manifest, copy a patch into the image, or defer install, fetch, toolchain selection, generator download, or package-manager resolution to runtime.

Prefer capabilities already present in the selected base. Install a system package only for a demonstrated missing requirement; pin it when the selected distribution provides a stable supported version. Do not reinstall a package manager or replace the repository's declared toolchain without evidence.

Use a compile-only build when it is needed to materialize lazy inputs, validate native integration, or keep offline runtime work practical. A locked fetch or configuration alone is enough only when the fresh offline non-root proof shows that nothing remains missing. Disable optional VCS stamping only through a supported command-scoped option when the pristine context lacks usable metadata; never fabricate history or add broad Git trust configuration.

For source-linked or editable project activation, provision the complete declared dependency set first. A no-dependency activation option is valid only after that closure is proved and only when later files resolve from live `/app` source.

Every required install, fetch, verification, and preparation step must fail the build when it fails. Do not use failure suppression, mutate tracked source for convenience, delete tests, narrow default behavior, or treat an optional unreliable cache warmer as required provisioning.

---

# 4. Preserve live source and non-root behavior

The image is an environment, not an implementation snapshot. A source change materialized after the build must become authoritative without rebuilding the image. Use repository-supported source-linked loading where needed, and ensure ordinary compilation invalidates stale artifacts.

Repository-native untracked dependency, generated, or build output may be produced during construction when normal tooling creates it. Treat it only as offline material or cache. It must not shadow current `/app` source, a changed manifest, or a tracked generated output supplied by a patch.

Every canonical state execution starts in a fresh container at `/app`, with runtime networking disabled and the selected numeric non-root identity. Environment observations may share one disposable smoke container when they cannot affect a later cell, but no canonical cell may inherit another cell's filesystem, process, cache, or generated state. Nothing may rely on writable `/root`, a developer home, mounted host caches, privileged services, credentials, or hidden host configuration.

The selected identity must be able to create, edit, rename, and delete every legitimate repository path required to materialize the supplied post-build states. Required dependencies and fixtures must be readable; build, cache, scratch, result, home, and configuration paths must have only the access their tools need. Confirm parent traversal, executable bits, symlinks, Git usability when required, and shared-library lookup without falling back to inaccessible root-owned state.

Use one representative numeric non-root identity only when no exact identity was supplied, and report that limitation. Add another identity or inherited-configuration probe only when a concrete repository-specific ownership, fixed-home, cache-owner, proxy, or loopback risk remains unresolved.

Every referenced path, module, target, command, and environment setting must exist at the saved pin or be provisioned through the verified dependency closure.

---

# 5. Prove the final environment once

Use the exact final Dockerfile candidate, exact Stage-04 artifacts, and a disposable proof root.

1. Verify `Base Commit.txt`, both patch digests, the recorded test-only, solution-only, and combined tree identities, and the Dockerfile bytes.
2. Build one image using the standalone Dockerfile and a fresh clean checkout at the saved pin as the repository context, with neither patch applied and the Dockerfile absent from that context. Ordinary immutable base and package caches may be reused through their normal keyed mechanisms, but a manually prepared image or dirty task-local context cannot substitute for this build.
3. Inspect the build log and resulting filesystem for swallowed failures, indirect repository-test execution, missing context, tracked-source mutation, inaccessible dependency state, or stale authoritative artifacts.
4. In one disposable offline non-root smoke container, verify the shell, declared toolchain, dependencies, subprocess tools, reporters, caches, scratch and result paths, and required writes through the smallest nonempty repository-native observations that exercise each distinct environment route. Discard it before the canonical cells.
5. Run the four cells below once each. Every cell starts from the same built image in a fresh offline non-root container, applies only the named exact patch bytes without manual repair or runtime provisioning, verifies the resulting content-and-mode state against the applicable Stage-04 tree identity, executes one canonical command with a fresh output path, parses its JUnit, and is then discarded.

   | Materialized state | Command | Required result |
   |---|---|---|
   | `test.patch` only | `./test.sh --output_path /tmp/proof-base.xml base` | Exit zero; baseline identities and outcomes match the frozen Stage-02 result. |
   | `test.patch` only | `./test.sh --output_path /tmp/proof-new.xml new` | Expected nonzero feature-red result; authored identities, failures, skips, and diagnostics match the frozen Stage-02 result, with no environment or harness failure. |
   | `test.patch` then `solution.patch` | `./test.sh --output_path /tmp/proof-base.xml base` | Exit zero; baseline identities and outcomes match the frozen combined result. |
   | `test.patch` then `solution.patch` | `./test.sh --output_path /tmp/proof-new.xml new` | Exit zero; authored identities and outcomes match the frozen combined result. |

6. Confirm every cell uses current `/app` source without installation, download, image rebuild, stale generated output, or prebuilt-snapshot shadowing.
7. Remove the image when it was created only for proof and all transient evidence.

This proof classifies environment capability only. A different behavioral outcome, baseline regression, harness defect, patch conflict, or identity mismatch is returned to its owning earlier stage; it is never hidden or redefined here. The Stage-02 pristine red evidence and Stage-03 combined green evidence remain authoritative only for the exact state identities Stage 04 bound.

Invalidate proof proportionally:

| Changed input | Repeat |
|---|---|
| Saved pin, Dockerfile, resolved base image, build context, provisioning, lock, or dependency closure | Rebuild and repeat the smoke proof and all four cells. |
| Patch change that alters dependencies, generated prerequisites, toolchain needs, or accepted context | Reconcile closure, rebuild, and repeat the smoke proof and all four cells. |
| Test-owned source or harness change with identical environment closure | Reuse the image; repeat all four cells. |
| Solution-only source change with identical environment closure | Reuse the image; repeat only the two combined cells. |
| Evidence wording or inventory with identical authoritative bytes and identities | Repeat only the affected consistency check. |
| Public description only | No Stage-05 proof is invalidated. |

Batch environment-affecting corrections before rebuilding. Do not rebuild or rerun a clean command merely for a newer timestamp.

---

# 6. Freeze and return

Inspect the complete final Dockerfile once. Confirm that every instruction serves the pinned repository, all required steps fail loudly, the final frame is intact, no test executes during construction, no source or patch is embedded improperly, and no speculative package, credential, host path, or authoring-only material remains.

Freeze the Dockerfile bytes only after the clean build and offline proof. Record its SHA-256 digest, the prescribed and resolved base-image identities, and the built-image identity. A Dockerfile or environment-affecting input change invalidates only the evidence identified in Section 5; otherwise do not begin another review or proof cycle.

Return **COMPLETE** with:

1. The exact final `Dockerfile`, its SHA-256 digest, and byte size.
2. The full commit from `Base Commit.txt`, the clean external build-context route and repository-state verification, the prescribed base reference, its resolved immutable identity, and the built-image identity.
3. The reconciled dependency closure across the pristine, test-owned, and solution-owned states, including required pinned additions.
4. Clean build evidence and confirmation that no repository test executed during construction.
5. Fresh offline non-root evidence for tools, dependencies, paths, permissions, writes, and current-source visibility, including the exact or representative runtime identity used.
6. The exact Stage-04 patch digests and reconstructed state identities, plus all four fresh-container status/JUnit results bound to the final image.
7. Any bounded earlier-stage repair made, why it was necessary, and which Stage-05 evidence was repeated.

Persist no report, plan, readiness file, helper, image archive, cache, container, or proof directory. Return **BLOCKED** with every unmet requirement, its exact input or authority, and the smallest earlier-stage or environment decision needed to resolve it.
