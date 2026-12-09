---
name: olympus-docker
description: Write the Olympus Dockerfile (official base image, /app, offline after build, non-root model uid 1000 writable, rebuild-safe) and prove it with the 4 offline non-root cells (Stage 05). Use for Stage 05 and Dockerfile, Environment, rebuildSafe, harborSafe or offline/non-root findings.
---

# Dockerfile and offline environment (Stage 05)

Rules: `stages/05-docker.md`, `RULES.md` §2. Templates: `templates/docker/Dockerfile.<lang>`.
Approved examples: `reference/approved/corpus/*/Dockerfile` (Go: ferret; Rust: egglog, fe, FlexFEC, rhai;
JVM/Gradle: sirix, geode, teavm; C++: ladybug).

Checklist (the Dockerfile-guidelines precheck grades these):
- `FROM public.ecr.aws/d3j8x8q7/olympus-base-<lang>:latest`; `WORKDIR /app`; `COPY . .`; final `CMD ["/bin/bash"]`.
- All deps fetched at build: Go `go mod download`/`vendor`; Rust `cargo fetch` + `cargo build --tests` (and nextest if used);
  Gradle `--offline`-ready cache in `GRADLE_USER_HOME=/opt/gradle-home` (resolve all configurations), Maven `dependency:go-offline`;
  Python editable install (`pip install -e .[test]`) or document the invocation in the description; npm `ci`.
- Pin every tool you add (exact versions, checksums for downloads). Don't reinstall tools the base image has.
- No test execution in any RUN (compile-only is fine: `go build ./...`, `cargo build --tests`, `gradlew classes testClasses`).
- Non-root: `chmod -R a+rwX /app <every cache/tool home>` as the last root step. Don't add `USER`/`ENTRYPOINT`.
- Memory-aware parallelism (`-j` from MemAvailable / cgroup limit, ~2 GB per job) for C++/Rust/Gradle heavy builds.
- `git config --system --add safe.directory '*'` when tooling needs git in /app.
- Must work with neither patch applied, and pick up patched source without rebuild (no stale installed snapshot).

Proof: `bash scripts/local_gate.sh <problem>` (build from a clean pinned checkout with the Dockerfile outside the
context, then 4 fresh containers `--network none --user 1000:1000`: test-only base/new, combined base/new).
If docker isn't available in this environment, say so and list the 4 cells as UNPROVEN.
