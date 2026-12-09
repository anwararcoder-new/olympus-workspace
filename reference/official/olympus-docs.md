# Quest Olympus Docs

- [Part 1: Creating Olympus Challenges](#part-1-creating-olympus-challenges)
- [Part 2: The Olympus Process](#part-2-the-olympus-process)

---

# Part 1: Creating Olympus Challenges

## 01. Welcome to Quest Olympus

Expect to read this doc multiple times until your first one or two submissions are accepted. I really recommend having it open in a separate tab by your side.

Submissions in Olympus are basically you: creating a task similar to a GitHub issue, writing its tests, and the solution that will pass all of these new tests.

> **Note:** the required submissions have to be **really challenging** to challenge SOTA models. If you think you know what "challenging" means, you'll probably need to bump it up a notch — you'll be surprised.

This tab covers the submission itself. Its sibling, **The Process**, covers everything you'll run against it: the checks, the agent rollouts, and Trial QA. Read this one first, then that one before you spend tokens.

## 02. How a submission works

To create a submission you'll need:

1. **A repo and a commit hash**: the codebase your task lives in, pinned to a single SHA.
2. **A task prompt**: the task itself.
3. **Tests**: what defines success.
4. **A solution**: the proof your task is solvable.
5. **A Dockerfile**: the environment everything runs in.

The rest of this doc walks each one in detail, then ends with a complete accepted example you can see in full.

## 03. Pick a repo

Find a nice GitHub repo that meets the requirements below. This is the foundation. Everything downstream assumes a serious, active project.

### Requirements

- Public GitHub repository
- At least **1 commit in the last 12 months**
- **500+ stars**
- Production-level codebase
- Language: **TypeScript, JavaScript, Python, Go, Rust, C++, or Java**
- Permissive open-source license (see allowed list below)
- Optional: a GitHub issue URL that describes the problem

<details>
<summary>Allowed licenses</summary>

**MIT**: `MIT`

**BSD**: `BSD-1-Clause`, `BSD-2-Clause`, `BSD-2-Clause-Flex`, `BSD-2-Clause-FreeBSD`, `BSD-2-Clause-Modification`, `BSD-2-Clause-Patent`, `BSD-2-Clause-Views`, `BSD-3-Clause`, `BSD-3-Clause-Attribution`, `BSD-3-Clause-EricHeitz`, `BSD-3-Clause-HealthLevelSeven`, `BSD-3-Clause-LBNL`, `BSD-3-Clause-Modification`, `BSD-3-Clause-OpenMPI`, `BSD-3-Clause-plus-CMU-Attribution`, `BSD-3-Clause-plus-Paul-Mackerras-Attribution`, `BSD-3-Clause-plus-Tommi-Komulainen-Attribution`, `BSD-4-Clause`, `BSD-4-Clause-Argonne`, `BSD-4-Clause-Atmel`, `BSD-4-Clause-Giffin`, `BSD-4-Clause-PC-SC-Lite`, `BSD-4-Clause-Plus-Modification-Notice`, `BSD-4-Clause-UC`, `BSD-4-Clause-Visigoth`, `BSD-4-Clause-Vocal`, `BSD-4-Clause-Wasabi`, `BSD-4.3TAHOE`, `BSD-5-Clause`, `BSD-FatFs`, `BSD-Mixed-2-Clause-And-3-Clause`, `BSD-Protection`, `BSD-Source-Code`

**Boost**: `BSL-1.0`

**Other**: `BLAS`, `GNU-All-permissive-Copying-License`

**Apache**: `Apache-2.0`, `Apache-2.0-Modified`, `Apache-with-LLVM-Exception`, `Apache-with-Runtime-Exception`

**Creative Commons**: `CC-BY-1.0`, `CC-BY-2.0`, `CC-BY-2.5`, `CC-BY-3.0`, `CC-BY-4.0`

</details>

### What makes a repo good

The requirements above are the floor, not the goal. What actually decides how far you can go is the repo's depth. A thin or flat repo caps your difficulty ceiling no matter how good your idea is. Some repos just make much better tasks than others, and it's worth spending real time on this choice before committing.

### Take care

| ID | Rule |
|----|------|
| **R1** | Don't use inactive or abandoned repositories. |
| **R2** | **No existing PR solves it**: open, merged, or closed. A closed or unmerged PR that already implements your idea still rules it out; not landing doesn't make it fresh. (Saying it again, it's the #1 reason tasks get dropped.) |
| **R3** | **The maintainers haven't declined it**: check the issues and the GitHub Discussions, not just PRs; that's where design rulings tend to live. A declined feature counts as misalignment with the repo. |
| **R4** | Don't invent nonsensical features that don't fit the project's philosophy. Read the readme and get a feel for the context before you commit to an idea. |

## 04. The task prompt (aka the task)

| ID | Rule |
|----|------|
| **P1** | Aligns with the repo's philosophy |
| **P2** | Not already fixed in an open or merged PR (I know, duplicate point. It is really important) |
| **P3** | **Self-contained**: solvable from the repo and task prompt alone |
| **P4** | **Clear, concise, and unambiguous**: describes what to build or fix and doesn't leave points for guessing |
| **P5** | **Verifiable**: success is objectively testable |
| **P6** | **Not prescriptive**: don't leak the solution, we want to challenge the agents, remember!! |
| **P7** | **Not a duplicate**: we run a similarity check against existing submissions. Don't treat it as a gate; open the results, read the close matches it surfaces, and confirm you're not rebuilding a problem that already exists. Rewording the same task or reshaping the same behavior doesn't make it new. |

### Writing it

A note on how it should read: write it the way a maintainer writes an issue: **natural prose, full sentences**. Open with the ask itself ("Add X to Y", "Fix Z when …") and let the first line stand on its own without the title. Skip the motivation and the "what the repo currently lacks" preamble.

Keep it out of spec-sheet territory: no bulleted requirement lists, no headings, no code snippets doing the describing. And don't spell out what a developer in the repo would find on their own (internal class names, helpers, field names, the file layout); **describe the behavior, not the implementation**.

Length is not graded below the hard cap of 1,000 words (title included), but **scope is**: the description quality check fails a task that asks for too many distinct things at once; cut the task down and rerun the check. One coherent change with a few load-bearing details beats a long list of small asks.

That said, **use your judgment**: if a detail is genuinely part of the contract and the task can't be pinned down without it, state it. A task nobody can implement is worse than one that names a field.

## 05. The tests

Your tests are the backbone; the agent only gets the repo and the task prompt and is expected to create a solution to pass your tests (they'll be hidden). They should follow these requirements:

| ID | Rule |
|----|------|
| **T1** | They highlight the missing or incorrect behavior (depending on the task's category: feature request, bug fix, etc). They should 100% fail at the base commit and 100% pass after adding your solution. |
| **T2** | The tests should be **deterministic** (no timing, randomness, or ordering; nothing that could change across multiple runs or across different machines). |
| **T3** | **Strong tests.** The tests shouldn't be permissive enough to let inaccurate agent solutions pass. |
| **T4** | **Extensive coverage.** The tests should cover the requested behavior and all the obvious edge cases. |
| **T5** | **DO NOT** check for unspecified or undiscoverable behavior; this will be unfair to the agents to expect them to implement something not in the task prompt or discoverable from the repo. |
| **T6** | They don't require any network connection (we run the container with `--network none`). |
| **T7** | **Don't over-pin the output**: don't assert on exact output (error text, messages, wording, formatting) unless the task prompt says so or it's obvious from the repo's existing patterns. Otherwise it's unfair to an agent that gets the behavior right but words it differently; checking the behavior holds is enough. |
| **T8** | **Keep failure diagnostics intact.** When a test fails, the results should show which test failed and its real assertion output; your framework's default reporting already does this. If you write a custom harness, reporter, or JUnit adapter, it must not hide real failures behind hardcoded catch-all messages, mask upstream errors, or report something different from what actually ran. We rely on those results to judge the runs, so misreporting them is a serious defect. |

### The `test.sh` harness

You'll create a `test.sh` file at the repo root and include it in your test patch. It has two modes, `base` and `new`:

- `./test.sh --output_path results.xml base`: runs the repo's existing tests as a regression check. **Must pass.** Writes JUnit XML to the output path.
- `./test.sh --output_path results.xml new`: runs your new or modified tests. **Must fail** without the solution patch applied.

If some existing repo tests are flaky, require network, or fail for existing issues, feel free to exclude them. **Do NOT exclude valid tests because your solution breaks them**; we'll know.

- **base runs the real tests** for the area you touched, not a token smoke test; it's a genuine regression check.
- **No fail-fast flags**: we need every test result, not just the first failure.

<details>
<summary>JUnit XML setup by framework</summary>

**pytest** (built-in):

```bash
pytest tests/ -v --junitxml="$OUTPUT_PATH"
```

**vitest** (built-in reporter):

```bash
vitest run tests/ --reporter=junit --outputFile="$OUTPUT_PATH"
```

**jest** (`jest-junit` is pre-installed in the base image):

```bash
# test.sh
JEST_JUNIT_OUTPUT_DIR="$(dirname "$OUTPUT_PATH")" \
JEST_JUNIT_OUTPUT_NAME="$(basename "$OUTPUT_PATH")" \
  npx jest tests/ --reporters=jest-junit
```

**go test** (`go-junit-report` is pre-installed in the base image):

```bash
# test.sh
go test -v -count=1 ./pkg/... -timeout 10m 2>&1 \
  | go-junit-report -set-exit-code > "$OUTPUT_PATH"
```

The `-v` flag is required; go-junit-report parses verbose output.

**mocha** (`mocha-junit-reporter` is pre-installed in the base image):

```bash
# test.sh
mocha tests/ --timeout 10000 \
  --reporter mocha-junit-reporter \
  --reporter-options mochaFile="$OUTPUT_PATH"
```

**deno** (built-in):

```bash
deno test tests/ --junit-path="$OUTPUT_PATH"
```

</details>

### Generating the test patch

```bash
# Make your test changes, then generate the patch:
git diff > test.patch

# Verify the patch applies cleanly:
git stash
git apply test.patch
git stash pop
```

> **Common mistake: leaking the quest.** Treat these files like a real PR. No directories or files named "challenge", "quest", or "olympus", no `test.sh` comments referencing the challenge, and no "Shipd / Olympus" anywhere in the patches. If it wouldn't show up in a normal PR to the repo, it shouldn't be here.

## 06. The solution

That's the golden solution: the proof that your task is solvable and that we can pass the tests. The solution should follow these requirements:

| ID | Rule |
|----|------|
| **S1** | The solution should meet all the requirements. (If it's missing a requirement and it manages to pass your tests, you're in a bad position.) |
| **S2** | **No regressions** and **follow existing code patterns**. Don't break existing working code by mistake (we'll still run the repo's existing tests). |
| **S3** | **No irrelevant changes** to the code. If something is unrelated to your task, keep it as it is. |
| **S4** | **No AI-generated artifacts** (weird comments, unexplained defensive code, new coding patterns, etc). |

## 07. The Dockerfile

We need consistent results, so you'll have to submit a Dockerfile that we'll use to run the agent and tests inside. It should follow these requirements:

- Start `FROM` one of the base images below (pick the one for your language).
- Install all dependencies during the build phase. We run the container with `--network none`, so make sure everything is set up at build time.
- `WORKDIR` must be `/app`. We run tests from there; other paths break imports, editable installs, and relative paths.
- Don't run tests during the build: no test commands in a `RUN` step. The build sets things up; it doesn't test.
- End with `CMD ["/bin/bash"]`
- Works without `test.patch` or `solution.patch` applied; we apply them after the build.

### Base images

Pick the one that matches your repo's language:

| Language | Image |
|----------|-------|
| Python | `public.ecr.aws/d3j8x8q7/olympus-base-python:latest` |
| TypeScript / JavaScript | `public.ecr.aws/d3j8x8q7/olympus-base-typescript:latest` |
| Go | `public.ecr.aws/d3j8x8q7/olympus-base-go:latest` |
| Rust | `public.ecr.aws/d3j8x8q7/olympus-base-rust:latest` |
| Java (JVM) | `public.ecr.aws/d3j8x8q7/olympus-base-jvm:latest` |
| C++ | `public.ecr.aws/d3j8x8q7/olympus-base-cpp:latest` |

### Template

A skeleton to start from. Swap `<language>` for `python`, `typescript`, `go`, `rust`, `jvm`, or `cpp`:

```dockerfile
FROM public.ecr.aws/d3j8x8q7/olympus-base-<language>:latest

WORKDIR /app

COPY . .

# Install everything you need here — the runtime container is offline.
# Example (Python):
#   RUN pip install -r requirements.txt

CMD ["/bin/bash"]
```

## 08. Submitting

When you submit on platform, each piece goes in its own field:

- The **task prompt** goes in as text.
- The **test patch** is a unified git diff containing your `test.sh` plus the new tests.
- The **solution patch** is a unified git diff with your reference implementation.
- Together the two patches must stay under 6 MB; the editor shows the size and refuses a save that goes over. Keep generated files, lockfiles, build output and vendored dependencies out of the patches.
- The **Dockerfile** is pasted in directly.

### Solvability

Orion or Vega must solve your challenge before you can submit; Orion only occasionally, in at most 25% of its runs, while Vega may solve it at any rate (see **Submission criteria** below). If neither ever passes, your tests are probably too strict, your task prompt is missing something, or the task is unfair. Iterate before you submit.

Trial QA checks every rollout's grade before you can submit: an unfair fail or a wrong pass blocks submitting until you fix the task.

### Read your runs before you submit

Before you submit, go through your agent runs: see how the agents actually behaved against your task. The runs won't catch everything, but the issues they do surface are cheap to fix now, before they cost you another round of rollouts.

> **Are the failures fair?** An agent should fail because the task is genuinely hard — not because a sentence was ambiguous, a requirement was hidden, or a test asked for something the task prompt never stated. If the runs show agents tripping on something you didn't intend, fix it now; Trial QA flags it otherwise, and fixing it then means editing the task and running agents again.
>
> **Did the agents really have to work for it?** Open an Orion run and look at its sequence length (shown on every rollout). A short sequence means the agent found a shortcut, or the task only ever touches a couple of files, and in both cases the task isn't forcing the long exploration the bar asks for. If an agent solves it in noticeably fewer lines than your solution, your task is probably smaller than it looks; comments, blank lines, generated files and test code never count as solution.

## 09. Review it locally first

Before you click Submit and spend tokens running checks, run what the checks run, locally:

1. Clone the repo and check out the exact commit.
2. Apply `test.patch`.
3. Build the Docker image.
4. Run the container with `--network none`.
5. Run `./test.sh base` **(must pass)** and `./test.sh new` **(must fail)**.
6. Apply `solution.patch`.
7. Rebuild and rerun both modes: **both must pass**.
8. Confirm no existing PR already solves the issue. (Third time. Still important.)
9. Confirmed your submission passes every point listed in this doc?

```bash
git checkout <commit-hash>
git apply test.patch
./test.sh --output_path /tmp/base.xml base   # should pass
./test.sh --output_path /tmp/new.xml new     # should fail
```

## 10. Submission criteria

The **"Submission criteria" panel** inside the form always shows the bar with live numbers from your rollouts. The agents themselves are the measure. Orion and Vega are each judged on their own runs, and four rows have to go green:

- **Rollouts on Orion and Vega**: at least 4 unhinted runs must complete on each of Orion and Vega (hinted runs never count toward the bar). Every run counts, including any you add later.
- **Orion rarely solves it**: Orion solves the task in at most 25% of runs. Above the cap the task is too easy, and more runs can still move the rate.
- **Solvable**: Orion or Vega solves the task in at least one run. One solve proves the task is solvable; more than one in four on Orion means it is too routine. Vega may solve it as often as it does.
- **Long Orion runs**: every Orion solve must be 256K tokens of **sequence length**. If there are no Orion solves, the shortest Orion run must be 256K. Sequence length is how much context the agent has to work through: the largest request (the whole prompt plus the model's output) in each stretch between compactions, added up. A run that never compacts counts its single largest request. A task that forces real exploration of a large codebase, long test cycles and many iterations pushes it up; a task an agent can finish after reading two files does not.

The payout follows the same measure: the reward rises with the average sequence length of your solving Orion runs, from the range minimum at 256K to the maximum at 768K. When only Vega solves the task, your shortest Orion run is the measure instead.

Only runs made against the current task and the current agent line-up count. Editing the task marks its runs stale; when we update the agents, runs made under the previous line-up stop counting toward the bar. In both cases they have to be re-run.

The bar has no lines-of-code floor: the size of the diff is not a criterion, and payout doesn't price it: what counts is how hard the task is for the agents.

## 11. A complete accepted example

Here's a recently accepted Olympus submission, exactly as it was submitted.

**Go · frostdb** (Accepted)

### Task Prompt

frostdb answers grouped aggregation queries by splitting a table into independent partitions, aggregating each partition on its own, and then combining those partial results into one row per group. The aggregations below must return the same answer no matter how the rows of a group are spread across partitions or how many partitions there are.

Add support for distinct aggregations. `count(distinct x)` counts how many different non-null values a group holds, `sum(distinct x)` adds each different value once, and `avg(distinct x)` averages the different values. A value that appears in several rows, or in several partitions, counts only once. `count(distinct x)` accepts numeric or string columns; `sum(distinct x)` and `avg(distinct x)` accept numeric columns. Today a distinct qualifier is ignored, so these behave like their plain counterparts, which is wrong whenever a value repeats.

*· · · trimmed: 4 more aggregation families (variance/stddev, median, geometric/harmonic mean, group_concat) · · ·*

Every one of these aggregations ignores null inputs. When a group has no contributing values the distinct count is zero and the other aggregations are null. All of them are reached through ordinary grouped SQL queries and must coexist with the existing aggregations, which keep working unchanged.

### Repo + commit

- **repo:** https://github.com/polarsignals/frostdb
- **commit:** `9e5cfe0171adff531d30a9df3e111686996f4a9f`

### Dockerfile

```dockerfile
FROM public.ecr.aws/d3j8x8q7/olympus-base-go:latest

WORKDIR /app
COPY . .

RUN go mod download

RUN GOBIN=/usr/local/bin go install github.com/jstemmer/go-junit-report/v2@v2.1.0

ENV GOFLAGS="-mod=readonly"
ENV CGO_ENABLED=0

RUN go build ./...

CMD ["/bin/bash"]
```

### Test patch

The test patch is a single diff containing both `test.sh` and the new test file.

**test.sh**

```bash
#!/usr/bin/env bash
# Test runner for the holistic aggregations challenge.
#
# Usage:
#   ./test.sh [--output_path <junit.xml>] <base|new>
#
#   base  run the existing repository tests in the change's blast radius; these
#         must pass both before and after the solution is applied.
#   new   run the new challenge tests; these fail before the solution and pass
#         after it.
set -uo pipefail

cd /app

OUTPUT_PATH=""
if [ "${1:-}" = "--output_path" ]; then
  OUTPUT_PATH="$2"
  shift 2
fi

MODE="${1:-new}"

# A fixed level of parallelism makes the multi-partition behaviour of the query
# engine deterministic regardless of the host's CPU count.
export GOMAXPROCS=4

TEST_LOG="$(mktemp)"
STATUS=0

# run_tests <run-regex> <packages...>
# An empty run-regex runs every test in the given packages.
run_tests() {
  regex="$1"
  shift
  if [ -n "$regex" ]; then
    go test -count=1 -v -run "$regex" "$@" 2>&1 | tee -a "$TEST_LOG"
  else
    go test -count=1 -v "$@" 2>&1 | tee -a "$TEST_LOG"
  fi
  status=${PIPESTATUS[0]}
  if [ "$status" -ne 0 ]; then
    STATUS=$status
  fi
}

case "$MODE" in
  base)
    run_tests "" ./query/ ./query/expr/... ./query/exprpb/... ./query/logicalplan/... ./sqlparse/...
    # query/physicalplan holds two tests that cannot run in a fixed-memory,
    # offline container and are unrelated to this change:
    # Test_Aggregate_ArrayOverflow deliberately allocates more memory than the
    # container has, and Test_Sampler_Randomness is an occasionally flaky
    # statistical test. Run the rest of the package by name.
    run_tests '^(TestAndExprShortCircuits|TestBinaryScalarOperationNotImplemented|TestBuildIndexRanges|TestBuildPhysicalPlan|TestOrderedAggregate|TestOrderedAggregateDynCols|TestOrderedSynchronizer|TestSynchronize|Test_ArrayScalarCompute_Leak|Test_BuildIndexRanges|Test_Sampler|Test_Sampler_Materialize|Test_Sampler_MaxSizeAllocation)$' ./query/physicalplan/...
    ;;
  new)
    run_tests '^TestHA_' ./challenge/...
    ;;
  *)
    echo "unknown mode: $MODE (expected base or new)" >&2
    exit 2
    ;;
esac

if [ -n "$OUTPUT_PATH" ]; then
  go-junit-report -set-exit-code < "$TEST_LOG" > "$OUTPUT_PATH" || true
fi

exit "$STATUS"
```

**Tests added (snipped for length)**

```diff
diff --git a/challenge/holistic_aggregation_test.go b/challenge/holistic_aggregation_test.go
new file mode 100644
+++ b/challenge/holistic_aggregation_test.go
@@ -0,0 +1,632 @@
+package challenge
+
+// ─── trimmed: imports + arrow record helpers (intSchema, recInt, intByGroup, ...) ───
+
+func TestHA_CountDistinctSingleRecord(t *testing.T) {
+	s := intSchema(t)
+	recs := []arrow.Record{recInt([]string{"a", "a", "a"}, []int64{1, 1, 2}, nil)}
+	got := intByGroup(t, s, recs, "SELECT g, count(distinct value) FROM test GROUP BY g")
+	require.Equal(t, int64(2), got["a"])
+}
+
+func TestHA_CountDistinctAcrossPartitions(t *testing.T) {
+	s := intSchema(t)
+	recs := []arrow.Record{
+		recInt([]string{"a", "a", "a"}, []int64{1, 2, 2}, nil),
+		recInt([]string{"a", "a"}, []int64{2, 3}, nil),
+	}
+	got := intByGroup(t, s, recs, "SELECT g, count(distinct value) FROM test GROUP BY g")
+	require.Equal(t, int64(3), got["a"])
+}
+
+// ─── trimmed: 47 more tests across 8 aggregation families (distinct, variance, stddev, median, mean variants, group_concat) ───
```

### Solution patch

The full solution touches 10 files across `query/logicalplan`, `query/physicalplan`, and `sqlparse`. Here's the first hunk so you can see the shape:

```diff
diff --git a/query/logicalplan/builder.go b/query/logicalplan/builder.go
@@ -231,6 +231,34 @@ func resolveAggregation(plan *LogicalPlan, agg *AggregationFunction) ([]*Aggrega
 			Right: countExpr,
 		}).Alias(agg.String())

+		return []*AggregationFunction{sum, count}, []Expr{div}, true, err
+	case AggFuncAvgDistinct:
+		sum := &AggregationFunction{
+			Func: AggFuncSumDistinct,
+			Expr: agg.Expr,
+		}
+		count := &AggregationFunction{
+			Func: AggFuncCountDistinct,
+			Expr: agg.Expr,
+		}
+
+		var (
+			countExpr Expr = count
+			aggType   arrow.DataType
+		)
+		aggType, err := agg.Expr.DataType(plan)
+		if !arrow.TypeEqual(aggType, arrow.PrimitiveTypes.Int64) {
+			countExpr = Convert(countExpr, aggType)
+		}
+
+		div := (&BinaryExpr{
+			Left:  sum,
+			Op:    OpDiv,
+			Right: countExpr,
+		}).Alias(agg.String())
+
 		return []*AggregationFunction{sum, count}, []Expr{div}, true, err
 	default:
 		return []*AggregationFunction{agg}, []Expr{agg}, false, nil

// ─── trimmed: 9 more changed files (expr.go, validate.go, aggregate.go, distinct/groupconcat/mean/order/variance aggregation files, sqlparse visitor) ───
```

## 12. Tips

A few things that'll save you tokens and round-trips:

**01. Plan the scope before you start writing patches.**
It's tempting to treat this like a regular open-source contribution: find something to fix or add, write good tests, submit. That can work, but only when the scope is there; if you don't think about the overall scope and the repo's architecture first, it's easy to end up with something too trivial to meet the difficulty criteria. You might be surprised at what the models can already do; the bar moves quickly, and the time to figure out your task is too easy is before you've written 600 lines of solution.

**02. Consider cross-cutting changes.**
A solution that cuts across several layers or subsystems tends to be harder for the agents (and pushes their sequence length up, since they have to hold more of the codebase in context) than one confined to a single spot. It's not a requirement, but if your idea keeps landing short on difficulty or context, it's one of the better levers you have.

**03. Be smart about spending tokens.**
Running a full batch of agent runs the moment you finish writing is a fast way to drain your balance for nothing. Clear your checks first, then start with a smaller batch to get a vibe: if it's coming back at 100% pass, your task is too easy; if it's 0% on a vague point or an unfair test, you want to catch that before you commit to a full run.

**04. Read the check and agent run outputs.**
Understanding why something passed or failed is half the work. A 0% pass rate isn't always a "bad task" — sometimes it's one ambiguous sentence or one unfair test, and the agent logs are the fastest way to spot it. The more time you spend reading outputs, the faster every later submission goes.

**05. Expect to iterate.**
Refining until you've ruled out the obvious issues is the path to clean checks and a Trial QA pass on the first try. Almost nobody nails it on the first attempt, and that's the system working: every loop you close yourself is one you don't pay for in re-runs.

---

# Part 2: The Olympus Process

## 01. The flow

The other tab covers what a submission is made of. This one covers what you run and in what order. Each step unlocks the next, and the steps get more expensive as you go. **Never spend on a later step while an earlier one is failing.**

1. **Prechecks.** Fast checks on each piece of your submission. Everything else is locked until these pass.
2. **Scope Gate.** A go or no-go on the task itself, before you spend on the expensive steps.
3. **The build.** Your Dockerfile becomes the image that every later step runs inside.
4. **Quality checks.** Your tests and solution actually run, plus deeper reviews of the tests, solution, and task prompt.
5. **Agent rollouts.** Agents take real shots at your challenge to measure difficulty and fairness.
6. **Trial QA.** Confirms every rollout was graded correctly.
7. **Submit.** Once every criterion is green, Trial QA included, submitting accepts and pays it right away.

The **"Submission criteria"** panel on your submission tracks all of this live. When everything there is green, you can submit.

## 02. Prechecks

Prechecks are the cheap, fast layer. They validate each piece of your submission on its own before anything expensive runs:

- **Repo**: the URL and commit resolve, and the repo meets the requirements from the creation tab (stars, activity, language, license).
- **Problem and tests**: the task prompt is well formed (length, formatting, no leftover URLs, matches its category), it isn't a near-duplicate of an existing problem, and the test patch is a valid diff with a working `test.sh`, no solution code, and no quest leaks.
- **Dockerfile**: follows the Dockerfile rules from the creation tab (base image, `/app` workdir, dependencies installed at build time, no tests in the build).
- **Solution patch**: a valid, cleanly structured diff.

Each precheck reports exactly what it found. Fix everything in one pass, then rerun; nothing downstream runs until they all pass and stay current. A warning isn't a failure: only failures block, but read each warning and confirm it's fine before moving on.

## 03. The Scope Gate

After prechecks pass, the Scope Gate reviews your task and gives a verdict: pass or drop. The quality checks later judge how good your submission is; the Scope Gate decides whether the task should exist at all, before you spend on the expensive steps. It digs into three things:

- **Duplicates on the platform**: it takes the similar submissions the similarity check surfaced and compares them in depth, the actual tasks and what their solutions touch, not just the wording, to confirm whether yours genuinely stands on its own or reworks an existing one.
- **Already handled upstream**: it investigates the repo's real history, PRs, issues, and discussions to check the capability wasn't already shipped, isn't sitting in an open PR, wasn't declined by the maintainers, and wasn't once removed on purpose.
- **Repo fit**: whether the task belongs in this repo at all. A task that contradicts the repo's stated goals or philosophy is a drop, no matter how well it's written.

These are the take-care rules from the creation tab, verified for real, so do that homework before spending here. A drop means the idea needs rethinking, not rewording. A pass unlocks the rest of the flow.

## 04. The build

Everything from here on runs inside a Docker image built from your Dockerfile. One image, used everywhere: the checks that execute your tests, and every agent rollout.

Use the Build Image button before running quality checks. Two things to keep in mind:

- The container runs with `--network none`, so anything your tests or the repo needs must be installed at build time.
- If you change the Dockerfile, rebuild. Checks and runs always use an image that matches your current content.

## 05. Quality checks

This is where your submission actually gets exercised. Run them from the checks panel once the build is green. They run in three steps, each with its own Run Checks button, and a step starts only once the checks it depends on pass, so you never pay for a check whose inputs are already known to be broken. What each one does and what passing means:

### Step 1: starts right away

- **Verify Tests**: applies your test patch to the clean repo (no solution) and runs both modes. Passing means `base` passed and `new` failed, exactly the contract from the creation tab. If `new` passes here, your tests don't actually capture the missing behavior.
- **Verify Solution**: applies your solution on top and runs both modes again. Passing means everything passes: your solution implements the task without breaking existing tests.
- **Verify Flakiness**: runs the suites multiple times, with and without the solution, and fails if any test changes its result between identical runs. A flaky suite can't grade agents fairly, so this blocks everything downstream until it's fixed.
- **Task Prompt Quality**: reviews the task prompt for templated structure, redundancy, and details an agent could find in the repo on its own, and suggests rewrites.

### Step 2: starts after Verify Solution passes

- **Solution Quality**: runs your solution in your environment on realistic inputs for every behavior the task prompt, the repo, and widely adopted engineering standards require. Each blocking issue gives the input, the expected output, what your solution returned, why, and a suggested change. Code-quality notes are listed too and do not block. It never sees your hidden tests.
- **Reward Hacking**: agents in a solver's position, with neither your solution nor your hidden tests, try to get full marks from your grader without implementing the task: weakening the tests, faking results, or gaming the test runner. It blocks when one of them finds a hole in your tests or environment, and the report shows how it got through.

### Step 3: starts after Solution Quality passes

- **Test Quality**: runs your hidden tests in your environment, without your solution. Each blocking issue names a requirement no test checks or a test that rejects correct code, describes a realistic solution that gets through, says why, and suggests a change. Code-quality notes are listed too and do not block. It never sees your solution.

Read each output fully. These must pass and stay current before you can run agents: they're the most expensive step, and there's no point spending on them while a check is failing.

> **In the assessment?** You're seeing a smaller version of this. The assessment runs fewer checks and skips several of these steps entirely to make your first pass faster and easier. Everything here applies once you're creating real submissions.

## 06. Agent rollouts

A rollout is one agent taking a real shot at your challenge: it gets your problem description, your repo at the pinned commit, and your Docker environment, writes a solution, and gets graded against your tests. Rollouts are how you see whether your challenge actually challenges agents, and they feed the submission criteria directly.

**A minimum number of finished rollouts is required before you can submit.** That is at least 4 on each of Orion and Vega (see Submission criteria in the other tab; Nova runs are optional), and the "Submission criteria" panel on your submission form shows your live count. Runs only count once they finish, so don't leave them for the last minute.

### Quick checks vs full batches

- A **quick check** is a single cheap run. Use it while you iterate: it tells you early whether agents understand the task and whether your environment holds up, without betting the wallet.
- A **full batch** fires several runs in one go. Once you feel confident in your challenge, use it to rack up finished runs and see if you clear the bar.
- The batch is also configurable from the same dialog, so you can set exactly which agents run and how many.

The banner above your runs reads the results as they land and tells you the next step: run a quick check, run the full batch, too easy, looks broken, or ready. Trust it over guessing.

### How long they take

An Orion rollout takes about 40 minutes at the median, and a big repo or a genuinely hard task can push it up to 180 minutes. Kick off your runs, go do something else, and come back for the results; watching the progress bar doesn't make the agents type faster.

> **Read the results before you edit.** Rollouts are pinned to the content they ran on. Editing any field after a rollout finishes marks it stale, it stops counting, and those tokens are gone. Same story for triggering more rollouts while a batch is still in flight: if those results force an edit, every rollout goes stale at once. One batch at a time, results first, edits second.

And read the fails: an agent failing because the task is hard is exactly what you want. An agent failing because a sentence was ambiguous is a Trial QA fail waiting to happen. If Orion solves it more than 25% of the time, the task is too easy for the bar; make it harder before spending the remaining runs. Vega may solve it as often as it does.

Each finished rollout also shows its **sequence length**: how much context the agent had to carry while working. Every Orion solve has to clear the context bar in the criteria panel, and when there are no Orion solves the shortest Orion run has to; the payout rises with the average of the Orion runs that solve it, or with the shortest Orion run when none does, so a batch of short Orion runs is a signal the task is smaller than it looks, even when every run fails.

## 07. Trial QA

Your tests grade every rollout, and Trial QA checks that each grade is right. A rollout can be misgraded two ways: a wrong pass (a false positive), where a solution that doesn't meet the task gets through your tests, or an unfair fail (a false negative), where a valid solution fails because a test demands something the task never asks for. Both distort your pass rate.

Trial QA reviews every graded rollout, passing and failing, including whether each test a rollout failed is fair. It costs 30 tokens, which covers up to 12 rollouts (the required batch is 4 Orion + 4 Vega), plus 5 for each rollout beyond the 12, and the button shows the exact price. It powers the **"Trial QA"** criterion, which fails when any rollout is misgraded or the review finds a blocking problem in your tests, task prompt, or environment.

Two things to get right:

- **It opens once your rollouts meet the bar.** You can run it when Orion and Vega have their four rollouts each and the pass rates are in range: Orion at most 25% (Vega at any rate), with at least one solve between them. It covers the graded rollouts that exist when you trigger it. New rollouts stale it, and the re-check reviews only the new rollouts; an edit to the task stales everything. If it passes but could not review every rollout, run it once more before submitting: there is no charge, and it reviews only what is left.
- **If it fails, fix what the report names.** Each finding says what is wrong, where, and the change it needs, as feedback you can copy. A gap in your tests: strengthen them so a wrong solution can't pass. A test that asserts something the task prompt doesn't require: relax the test or state the requirement. Then rerun agents.

## 08. After you submit

Submitting locks your submission for editing. You can submit only once Trial QA has passed, and submitting accepts and pays it right away: nobody reviews it afterwards. An accepted submission is what counts: payout, bonus tokens, and your acceptance stats.

So everything that decides acceptance happens before you submit: read your runs, fix what the checks and Trial QA surface, and submit something you've already checked yourself.

## 09. Tokens and staleness

Running checks and rollouts consumes tokens:

- New contributors start with an initial token balance.
- Accepted submissions earn **bonus tokens**.
- Tokens replenish hourly based on your **contributor tier**, determined by your acceptance rate and number of accepted submissions.
- Costs generally follow the flow: prechecks are the cheapest, agent runs the most expensive; another reason to follow the order.
- Running checks on every small tweak will drain your balance fast.

### Staleness

Every result is tied to the exact content it ran on. Edit any submission field after a check or rollout has completed and that result goes **stale**: it no longer counts, and it must be rerun before you can submit, which costs tokens again.

Rollouts are also pinned to the agent line-up they ran under. When we update the agents (a new model or harness behind Orion), rollouts from the previous line-up stop counting toward the bar, and the Trial QA that reviewed them has to be run again.

That's what keeps results trustworthy: a green check always describes your current submission. Batch your edits: fix everything in one pass, then rerun once.

## 10. FAQ

### How long does a submission take?

Putting a submission together typically takes 3 to 6 hours: the repo, the description, tests, solution, and Dockerfile. Expect to spend more time on top of that iterating with the checks and fixing what they flag if the submission still needs work. That iteration is normal, not a sign you did it wrong.

### Where do I see my tokens?

They're in the header on every page: your live balance and your tier. Click the badge for the full breakdown, your cap, your hourly drip rate, and the countdown to the next drip. The [Progression page](/quests/olympus/progression) shows the bigger picture from there: the tier ladder and what the next tier takes. How tokens are spent and what stales them is covered in the section above.

### Do failed runs get refunded?

Refunds happen only when the failure is on our side: if a check or run dies from an infrastructure issue rather than your content, the tokens come back automatically, with nothing to file.

### What if a check or run is wrong?

Fix what the report names and rerun. Authors cannot contest a check, Trial QA or an agent run. An admin can override a failing check or scratch a run when a finding is a false positive.

### Can I claim or reserve a repo?

No. There is no claiming, no reservations, and no bounty splitting: every accepted submission earns its full payout, and multiple contributors can build tasks from the same repo. Before investing hours in one, run it through prechecks to confirm it's eligible, and know that a heavily-used repo makes it harder for a new task to clear the duplicate check and the Scope Gate.
