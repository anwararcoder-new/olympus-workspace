# Keep only the rows LIMIT can read: steps and lessons learned

A problem on `MontFerret/ferret` (Go), category **refactor**. Accepted on 26/11/2026 at 4:45 pm, after the 17/11
update (the 256K rule).

This file explains how the problem was made and why, which problems came up and how they were solved, and what you can
take for your own problem.

---

## 0. The summary in 10 points

1. **Length comes from the work.** Orion has to solve with a run of 256K or more.
   - In this problem, every Orion run that finished in a single window failed. There were 13 of them, from 205K to 245K.
   - The four times Orion solved were all compacted, from 297K to 362K.
2. **The work here is genuinely large.** The solution has to touch 4 layers:
   - the compiler;
   - a new instruction in the VM;
   - a bounded heap in the runtime;
   - clearing registers after the loop.

   And all of it has to happen while the results stay exactly like Basic for every query shape.
3. **This is the right shape of failure.** Every failing run in the last round failed only 1 to 3 of the 58 tests, all
   on two requirements the description states plainly. That is why the judges called it fair, and Trial QA passed
   with 0 blocking.
4. **The number of sentences in the description matters.** DQ passed the versions with 14 and 15 sentences and failed
   the 16-sentence version twice. The fix was to cut a whole sentence, not words.
5. **If every Orion run fails on the same line,** the problem is in the description: write the missing sentence, don't
   add a test.
6. **Any base quirk the description doesn't state fails even the best runs.** Either state it in a plain sentence or
   remove it from the tests.
7. **TQ treats any slack in a test as a hole.** The cap has to be exact, with no "+1 just in case".
8. **When TQ or SQ names one case,** try all its siblings and close them all in one push.
9. **Before any change to the tests,** run the new tests on the real trees of the earlier Orion runs, and add only what
   all of them pass.
10. **Run Orion one at a time,** and read each run before paying for the next.

---

## 1. The problem

### The feature

ferret has an optimization level called Full. When a query has `FOR ... SORT ... LIMIT`, the sorter in the base keeps
every row until the end of the loop, then sorts and cuts.

What is required:
- The sorter keeps no more than offset+count+1 rows while it collects.
- Dropped rows are not left referenced by any register after the loop ends.
- Every result stays exactly like Basic.
- The disassembly shows one `DSETLIM` per bounded sort, and none at all under None or Basic, or when debugging is on.

### When a sort can be bounded

- When there is no clause between SORT and LIMIT.
- When the LIMIT values are constant for the whole loop: a number, a parameter, or a variable defined outside the loop
  and not obscured by a VAR that the SORT redefines.
- If the query has any assignment or delete of a member, the sort is not bounded. That includes `ARRAYS::MUT` and
  `OBJECT::MUT` under any name.

### Why refactor

The site's category check rejected "feature" and accepted "refactor", because the problem is an optimization: the
behaviour visible from outside does not change.

### The files

**`meta.md`:** the description. 262 words and 14 sentences in 5 paragraphs; the problem's author wrote every sentence
by hand.

**`solution.patch`:** 22 files (+1434 -49):
- the compiler: `loop.go`, `loop_sort.go`, `loop_helpers.go` (+478), `loop_collect.go`, `core/loop.go`,
  `core/symbols.go`, `call_resolver.go`;
- the VM: `vm/sort_limit.go` (new) and `vm.go`;
- the runtime: `data/sorter_bound.go` (new: the bounded heap), `sorter.go`, `sorter_multi.go`;
- the opcode, validation and liveness, and two paragraphs in the docs.

**`test.patch`:**
- one new test file, `sortlimit_5d2e_test.go`, with 58 tests;
- `test.sh`;
- the random suffix `5d2e` is in the name so it never collides with a file or test the solver makes.

### How the tests measure (the oracles)

- **Parity:** the same query runs under Basic and under Full and must give the same rows.
- **Memory:** the number of rows still held is measured with Go `weak` pointers and two `runtime.GC()` calls from a
  host function, then compared with the cap exactly.
- **Bytecode:** the number of `DSETLIM` in the disassembly.

---

## 2. Final result

| | Result |
|---|---|
| Prechecks | 5/5 |
| Scope Gate | PASS |
| Quality checks | 7/7: verifySolution, verifyTests, flakiness, DQ, SQ (0 blocking), TQ (0 blocking), rewardHacking |
| Orion | 1/4. The solve 362,074 (compacted). The other three 205K, 219K and 333K |
| Vega | 0/4, from 449K to 516K |
| Trial QA | PASS, 0 blocking |
| Rebuild-safe | both PASS |

Each run's details are in `RUNS.txt`; every check's report at acceptance time is in `checks.json`.

### Why the failing runs failed

All seven failing runs failed only 3 tests:

| Test | Failed in | Requirement in the description |
|---|---|---|
| `DroppedRowsReleasedInEveryLoopForm` | 7 of 7 | sentence 3: dropped rows are not left referenced, in every loop form, after COLLECT, and after another SORT |
| `VarLimitKeepsTheFullSort` | 5 of 7 | sentence 4: if a name in the LIMIT shares a VAR, or is obscured by a VAR the SORT redefines, the sort is not bounded |
| `DroppedRowsAreNoLongerHeld` | 5 of 7 | sentence 3 |

---

## 3. The road to acceptance: 8 days and 46 runs

**19/11: the start.**
- What happened:
  - we chose the problem (G1) and made the reference, the blind solver, the mutation gate, and Linux;
  - on the first upload, verifyTests, verifySolution and flakiness failed on two upstream tests: one runs `go run` in a
    nested module and needs the network, the other measures time in milliseconds.
- What we did: both were skipped by name in the base arm of `test.sh`.

**19/11 evening: SQ failed (2 blocking).**
- What happened:
  - a dropped row stayed referenced in a register after the loop;
  - a sort that cuts nothing cost +73% allocations.
- What we did:
  - registers are now cleared at the end of the loop;
  - rows now go into the sorter's own list until they pass the limit.

**20/11: TQ failed 3 times (3 findings, then 2, then 1).**
- What happened: slack in the cap (+2), and different VAR forms such as `VAR v = (n)`.
- What we did: the cap became exact. From the second round on we closed every surviving mutant of the same family at once.

**20 and 21/11: first runs.**
- What happened: Orion solved 3 of 4 (335K, 360K and 297K), more than the limit (25%).
- What we did: two fair tests tied to sentences of the description were added.

**21/11: Re-eval, then Trial QA failed.**
- What happened:
  - the 297K Orion solve was judged **FAIL_FALSE_PASS**, because it keeps every row when the key is an array or object;
  - there was also a CRITICAL finding on the reference: a key that changes inside the loop makes Full differ from Basic.
- What we did:
  - the reference now refuses the bound when the query has any member assignment or delete;
  - the problem's author wrote a new sentence about it.

**21 and 22/11: SQ failed twice and TQ failed twice.**
- What happened:
  - SQ: once the reference refused a correct case (`VAR y = x`), once `USE ARRAYS::MUT AS M` slipped through unseen;
  - TQ: the MUT functions had no tests, then lowercase names and aliases had no tests.
- What we did: names are now resolved exactly as the compiler resolves them, and 8 MUT tests were added.

**22/11: Orion 0/3.**
- What happened: all three ignored the MUT functions, and two of them did not bound the sort when the LIMIT value was an
  object or a Duration.
- What we did: the author wrote two new sentences: MUT under any name, and LIMIT accepts values of any type.

**22/11: DQ failed the description twice on requirementCount.**
- What happened: the description was 16 sentences (290 words, then 272).
- What we did: a whole sentence was cut, leaving 15 sentences and 249 words, and it passed.

**23/11: all 7 checks passed, but Orion 0/6.**
- What happened:
  - four finished in a single window (216K to 245K);
  - two compacted (373K and 358K) and failed only on unstated quirks: a VAR sharing the LIMIT's name, or a VAR the SORT
    redefines.
- What we did: the author extended the sentence with "and not obscured by a VAR declared by the SORT".

**24/11: SQ failed (2 blocking).**
- What happened:
  - composite keys were dropped before being compared;
  - rows stayed held after COLLECT.
- What we did: a new sentence about the failing comparison, and a fix in the reference.

**25/11: TQ asked for 4 cases, then Orion 0/4.**
- What happened: when we tried the new tests on the 10 real trees, the line TQ asked for failed in all of them.
- What we did: that is a wall the description has to carry, so two new sentences were written (now sentences 1 and 3).

**25 and 26/11: SQ failed 4 times in about a day.**
- What happened:
  1. the source register was closed wrongly;
  2. compile time (800 functions: 7.9 times slower);
  3. a missing parameter was reported twice;
  4. then it was reported in a different order.

  The last three had one cause: the solution loaded the LIMIT value early, or twice.
- What we did: in the final solution the VM reads the value itself (a constant, a parameter by name, or a register), and
  the compiler loads nothing extra.

**26/11: last TQ, and acceptance.**
- What happened: TQ asked for one line (FILTER before SORT). We tried it and its siblings on the 10 real trees before
  adding it.
- What we did:
  - only what the 10 trees passed was added;
  - then came Orion 1/4 (362K, compacted), Vega 0/4, and Trial QA PASS;
  - the problem was accepted.

---

## 4. The basic steps (follow them for your problem)

1. **Pick a piece of work that makes runs long.**
   - The problem has to force the solver to read and write across several layers (here compiler, VM and runtime).
   - Avoid the trap: one small detail the solver either sees or doesn't. A trap does not lengthen runs.
2. **Make sure the idea is new,** from issues, PRs and the plagiarism precheck. And make sure the repo still has room:
   ferret was at 46 of 50 at the time.
3. **Measure the base before writing any test.** Here we discovered, for example:
   - a VAR defined from a name shares the same register;
   - a list in LIMIT is read as the sum of its elements;
   - IterSkip runs before IterLimit, so the statements before LIMIT run on offset+count+1 rows. That is where the "+1"
     in the description comes from.
4. **Write the reference, then run a blind solver.**
   - The blind solver is a strong model on its own tree, without seeing the tests.
   - Here it scored 47/47 in 715K tokens. That means the description is sufficient.
   - The shortcuts it took become mutants for the gate.
5. **Run a mutation gate.**
   - Wrong solutions (family A): each must die on a named test.
   - Correct but different solutions (family B): must pass.
   - What you leave out on purpose (family U): recorded with numbers in `KNOWN GAPS`.
6. **Make a RULE MATRIX:** every test is tied to a sentence of the description. A test with no sentence is either
   removed or the sentence gets written.
7. **Run on Linux in the real image.** Make sure that:
   - the base fails every new test;
   - the reference passes them all;
   - the repo's whole suite passes (here 16,208 tests and 0 failures);
   - the new tests pass when run several times (flakiness).
8. **Upload and run the checks in order:** prechecks and the image, then Scope Gate, verifySolution, DQ, SQ, TQ and the
   rest. Put every fix in one push.
9. **Run Orion one at a time,** and read the justification of every failing run:
   - if it failed on a requirement the description states, the failure is fair;
   - if it failed on something not stated, either write a sentence or remove the test.
10. **Once runs exist, try every test change first.** Load the runs' trees and run the new tests on them (replay). If
    every run fails a line, that line is a wall the description has to carry.
11. **After the first Orion solve of 256K or more:**
    - run 4 Vega;
    - probe the passing run against every sentence of the description, so Trial QA finds no wrong pass;
    - then Trial QA.

---

## 5. The lessons in detail

### A. Length and the 256K rule

Orion made 21 new runs on this problem (re-evals not counted):

| Kind | Count | Length | Result |
|---|---|---|---|
| finished in one window | 13 | 205K to 245K | all failed |
| compacted | 8 | 297K to 373K | 4 solved when they ran (only one counted in the end), 4 failed |

- **Compaction is a condition, not a guarantee.** The work has to be large enough that serious runs pass the first window.
- **Vega was longer and failed every time** (449K to 516K).
- **Nova also failed every time:** it used 1.7 to 2.0 million tokens, before Nova was dropped from the criteria after 21/11.

### B. The description (DQ)

- **DQ counts requirements.** 14 and 15 sentences passed; 16 sentences failed twice. The final description is 262 words
  and 14 sentences.
- **When you shorten, cut a whole sentence.** A cut sentence takes its tests with it, so each of its tests has to find
  another sentence that covers it (that is what the RULE MATRIX is for).
- **The author wrote the whole description.** Every edit was a cut/paste from their own versions, and the description
  passed the AI lane without trouble.
- **Any base quirk the tests rely on needs a sentence that states it.** The sentence "not obscured by a VAR declared by
  the SORT" made those lines fair: a run that fails them now fails on something stated.

### C. The tests (TQ)

- **TQ treats any slack as a hole.** The cap was offset+count+2 and counted as a hole. Make it exact (offset+count+1).
- **TQ names the surviving mutants of one family round after round** (3, then 2, then 1). Save those rounds: when it
  names one, close every sibling that has a fair test in the same push.
- **But don't add a sibling that every real run fails.** Try it on the trees first, add what all of them pass, and
  record the rest with numbers in KNOWN GAPS.
- **Cover every form the sentence states.** "Under whatever name" means lowercase and uppercase, aliases with USE, and
  inside functions.
- **The solution doesn't touch the base's test files.** Editing one line of a `_test.go` file inside the solution made
  verifySolution fail with `base_tests_in_solution_files`.
- **Tests that fail upstream for reasons outside the problem** (network, time): skip them by name in the base arm.
- **The judges read test comments.** If a comment describes behaviour the description doesn't state, the judge takes it
  as evidence that the requirement is undocumented. Make the comment say what Basic does, and which sentence covers it.

### D. Solution quality (SQ)

- **SQ measures compile time against the base on large queries** (800 functions). Measure allocations per compile in a
  separate process, not time. Time here swung from 2 to 5 times because of Defender.
- **To prove a speed-up doesn't change behaviour,** compare the bytecode (JSON) of many programs before and after.
- **SQ reads the source that has another name after the loop** (LET, VAR, parameter, argument, an outer loop variable).
  If your solution closes or clears a register, try all of those cases.
- **If a new instruction needs a value the base loads later,** let the VM read it itself instead of loading it early or
  twice. Three SQ rounds in one day came from this.
- **In this compiler, don't put code before a label that was already emitted.** Jumps are fixed to fixed addresses,
  and that caused a hang in a test.
- **SQ also catches a reference that refuses too many cases** (`VAR y = x`). Try the reference on every form the
  sentence allows.

### E. Runs, judging and Trial QA

- **Orion solved 3 of 4 at first, so the problem was too easy.** It was made harder with fair tests tied to sentences,
  not by changing the description.
- **Re-eval re-judges old runs with the new tests,** so a solve can turn into a fail.
- **Trial QA reviews the solves.** The 297K Orion was judged FAIL_FALSE_PASS because it keeps every row in a case the
  description talks about. Before Trial QA, probe the passing run against every sentence.
- **A run that fails only quirk lines is recorded as unfair.** If it also fails a stated line, it is judged fair.
- **Any change to test.patch makes old runs stale.** 46 runs were made on the problem; only the last 8 counted.

### F. Way of working

- **Everything lives in the problem folder:**
  - `RULE MATRIX`;
  - `KNOWN GAPS`: the holes we leave, and the ready tools if a judge names one;
  - `FINAL TEXT PROVENANCE`: where every sentence came from;
  - every version of the description.
- **Before uploading:** CR=0, `test.sh` executable (100755), and the files you upload byte-for-byte identical to yours.
- **All of a round's fixes in one push,** because any push makes every check stale.
- **Prepare "levers" before you need them.** These are tests or sentences written and priced: you know what you'll do
  in the reference and the blind solver. You send one when a judge names something from that family.

---

## 6. Mistakes that cost us rounds

| Mistake | Caught by | Lesson |
|---|---|---|
| two upstream tests failing (network, time) | verifyTests, verifySolution, flakiness | run the whole suite with test.sh in the image before uploading, and skip by name |
| a line of a base test file inside the solution | verifySolution | the solution doesn't touch `_test.go` files |
| a cap with slack (+2) | TQ | the exact cap |
| the reference refusing a correct case (`VAR y = x`) | SQ | try the reference on every form the sentence allows |
| an alias for the MUT functions via USE | SQ | resolve names exactly as the compiler does |
| 16 sentences in the description | DQ, twice | cut a whole sentence |
| a quirk not stated in the description | Orion 0/9 | a plain sentence, or remove the lines |
| loading the LIMIT value early or twice | SQ, 3 times | let the VM read the value |
| a line every run fails | Orion 0/4 | that is a wall for the description, not a test |

---

## 7. Checklist before any push

- [ ] Every test tied to a sentence (RULE MATRIX).
- [ ] The base fails every new test and the reference passes them all, in the real image.
- [ ] The repo's whole suite passes.
- [ ] Mutation gate: every A died on a named test, every B passed.
- [ ] If runs exist already: replay the new tests on their trees.
- [ ] CR=0, `test.sh` executable, files identical byte for byte.
- [ ] The description is 15 sentences or fewer.
- [ ] Every fix in one push.

---

## 8. How to study this folder

1. **`meta.md` and `Title.txt`:** the final description.
2. **`RUNS.txt`:**
   - the round that was judged;
   - the tests the runs failed;
   - a table of all 46 runs, including the ones that went stale and the re-evals.
3. **`agent-runs/Orion-2-PASS_VERIFIED_...`:** the passing run.
   - compare its `solution-patch.patch` with our `solution.patch`;
   - look in `trajectory.json` to see where it compacted.
4. **`eval-result.json` in any failing run:** the verdict and its reasons, and how the judge tied the failure to a
   sentence of the description.
5. **`checks.json`:** every check's report at acceptance time. Start with `readiness`, then `dynamicChecks`.
6. **`Dockerfile` and `Base Commit.txt`:** the environment and the commit (`ac2db0dc`).
