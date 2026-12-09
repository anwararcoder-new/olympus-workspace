# Language blocks for test.sh.template

Copy the matching blocks into BLOCK 1–3. Replace `HASH` with the problem's `TEST_HASH`. Verify every flag against the
repo's pinned toolchain version before using it. Approved full harnesses to read: `reference/approved/corpus/*/test.patch`
(search for `diff --git a/test.sh`).

## Go (go-junit-report preinstalled in the base image)

```bash
NEW_FILES=( "pkg/area/feature_HASH_test.go" )
NEW_ID_REGEX='func (Test\w+)\(t \*testing\.T\)'
run_base() {
  # new tests live behind the build tag "featureHASH", so base neither compiles nor runs them
  go test -count=1 -timeout 1800s -skip '^(TestNeedsNetworkExact)$' -v ./... 2>&1 | tee "$SCRATCH/go.out"
  local s=${PIPESTATUS[0]}
  go-junit-report < "$SCRATCH/go.out" > "$REPORTS/base.xml"
  return $s
}
run_new() {
  go test -count=1 -timeout 1200s -tags featureHASH -run '^TestFeatureHASH' -v ./pkg/area/ 2>&1 | tee "$SCRATCH/go.out"
  local s=${PIPESTATUS[0]}
  go-junit-report < "$SCRATCH/go.out" > "$REPORTS/new.xml"
  return $s
}
```
First line of the new test file: `//go:build featureHASH`.

## Rust (cargo-nextest with JUnit, offline)

`.config/nextest.toml` (in test.patch) gets a profile:
```toml
[profile.ci]
fail-fast = false
[profile.ci.junit]
path = "junit.xml"
```
```bash
export CARGO_NET_OFFLINE=true
NEW_FILES=( "tests/feature_HASH.rs" )
NEW_ID_REGEX='fn (\w+)\(\)'          # pair with #[test] lines; tighten if helpers exist
run_base() {
  cargo nextest run --profile ci --workspace -j "$JOBS" -E 'not binary(feature_HASH)'; local s=$?
  cp target/nextest/ci/junit.xml "$REPORTS/base.xml" 2>/dev/null; return $s
}
run_new() {
  cargo nextest run --profile ci -j "$JOBS" --test feature_HASH; local s=$?
  cp target/nextest/ci/junit.xml "$REPORTS/new.xml" 2>/dev/null; return $s
}
```
Without nextest: `cargo test -- -Z unstable-options --format junit` needs nightly; prefer nextest (preinstall it in the Dockerfile, pinned).

## Java / Gradle

```bash
[ -d /opt/gradle-home ] && export GRADLE_USER_HOME=/opt/gradle-home
GRADLE=(./gradlew --no-daemon --offline --continue -q -x javadoc)
NEW_FILES=( "module/src/test/java/org/x/FeatureHASHTest.java" )
NEW_ID_REGEX='@Test(?:\([^)]*\))?\s+(?:public\s+)?void (\w+)\('
NEW_CLASS="org.x.FeatureHASHTest"
run_base() {
  # the new class calls API the base lacks; the whole source set compiles first, so stash it
  mv "${NEW_FILES[0]}" "$SCRATCH/stash.java" 2>/dev/null
  "${GRADLE[@]}" :module:test --tests 'org.x.existing.*'; local s=$?
  mv "$SCRATCH/stash.java" "${NEW_FILES[0]}" 2>/dev/null
  cp module/build/test-results/test/TEST-*.xml "$REPORTS"/ 2>/dev/null; return $s
}
run_new() {
  rm -rf module/build/test-results/test
  "${GRADLE[@]}" :module:test --tests "$NEW_CLASS"; local s=$?
  cp module/build/test-results/test/TEST-*.xml "$REPORTS"/ 2>/dev/null; return $s
}
```
Restore stashed files in `cleanup` too (add to the trap). Never `--fail-fast`.

## Java / Maven

```bash
MVN=(mvn -o -B -q -Dsurefire.failIfNoSpecifiedTests=false -DtrimStackTrace=false)
run_new() { "${MVN[@]}" -pl module test -Dtest='FeatureHASHTest'; local s=$?; cp module/target/surefire-reports/TEST-*.xml "$REPORTS"/ 2>/dev/null; return $s; }
```

## Python / pytest

```bash
NEW_FILES=( "tests/test_feature_HASH.py" )
NEW_ID_REGEX='def (test_\w+)\('
export PYTHONDONTWRITEBYTECODE=1
run_base() { python -m pytest tests -p no:cacheprovider -q --ignore=tests/test_feature_HASH.py --junitxml="$REPORTS/base.xml"; }
run_new()  { python -m pytest tests/test_feature_HASH.py -p no:cacheprovider -q --junitxml="$REPORTS/new.xml"; }
```
pytest reports parametrized ids as `test_x[case]`: set `NEW_ID_REGEX` to match how JUnit names them, or list them in a manifest.

## TypeScript / vitest or jest

```bash
NEW_FILES=( "src/area/feature.HASH.test.ts" )
NEW_ID_REGEX="(?:it|test)\\(\\s*['\"]([^'\"]+)['\"]"
run_new()  { npx vitest run src/area/feature.HASH.test.ts --reporter=junit --outputFile="$REPORTS/new.xml"; }
# jest: JEST_JUNIT_OUTPUT_DIR="$REPORTS" JEST_JUNIT_OUTPUT_NAME=new.xml npx jest src/area/feature.HASH.test.ts --reporters=jest-junit
```

## C++ / CMake + ctest (or gtest)

```bash
NEW_FILES=( "test/feature_HASH_test.cpp" )
NEW_ID_REGEX='TEST(?:_F)?\(\s*\w+\s*,\s*(\w+)\s*\)'
run_new() {
  cmake --build build -j "$JOBS" --target feature_HASH_test || return $?
  ./build/test/feature_HASH_test --gtest_output="xml:$REPORTS/new.xml"
}
run_base() { cmake --build build -j "$JOBS" && (cd build && ctest -j "$JOBS" --output-junit "$REPORTS/base.xml" -E 'feature_HASH'); }
```
Repos with their own e2e format (e.g. `.test` files) use the repo's runner; see `ladybug-single-direction-rels/test.patch`.
