# Lessons from revision_retention: Solution Quality, Test Quality, difficulty and sequence length

Problem: sirix "Drop old revisions and give their space back" (kh7dx1hrack6nkyhbqtb9dgdyx8gm8rb, v2).
Approved 2026-11-21. The full log is in `iterate/ISSUES.md` (§28-§87). This file keeps only what carries over to the next sub.

## 1. The content that got approved

| Part | Version |
|---|---|
| Description | Nov 18 text (a82bcc6c, 2,010 chars), with no hints added |
| Tests | Nov 18 tests plus the minimal Test Quality fix (d973f32e, 46 hidden methods) |
| Solution | the reference with every Solution Quality fix (70de878c) |
| Checks | VS, SQ, TQ, prechecks 5/5, Verify Tests, Flakiness, Task Prompt Quality and Reward Hacking all PASS |

## 2. The difficulty that got approved

**Runs that counted** (the 11-18 batch, re-graded on the final tests in the 11-21 Re-evaluation):

| Model | Result | Sequence length | Compacted |
|---|---|---|---|
| Orion | 0/4 | 327,673 / 380,925 / 391,007 / 436,899 | all 4 |
| Vega | **1/4** (PASS_VERIFIED, true positive) | pass 1,264,595; fails 1,014,389 / 1,096,523 / 1,121,692 | none |

What the readiness panel needed:
- **Vega at most 1/4.** Exactly one Vega pass was fine.
- **"Orion rarely solves":** 0/4 counted as satisfied.
- **"Long Orion runs":** the shortest Orion run must be at least 256K. Here it was 328K.
- **When Orion does pass, "Long Orion solves" judges the passing runs.** Their average must be at least 256K. On 11-19 a real Orion pass at 243,861 failed this check (§75/§76). A short Orion pass is worse than no Orion pass.
- **Every failure must be fair.** Each one must be a crash or a wrong value on something a description sentence promises.

### Sequence length: what actually moves it
- **Orion's context tops out at about 229-247K.** A run that never compacts reports at most about 247K, so it can never reach 256K. A run that compacts once reports about 296K or more. To clear 256K, an Orion run has to be long enough to compact.
- **Hints shorten Orion.** Three "X included" qualifiers cut the Orion average by about 70K (from about 372K to about 300K). The one pass they produced ended inside a single context, at 244K.
- **A named extra consumer lengthens Orion.** Adding the REST API clause raised compacted runs from 8/13 to 10/12. Mechanical breadth (another module the solver has to touch) adds horizon without adding a trap.
- **Vega runs much longer than Orion and never compacted here** (1.0-1.26M). Vega length is never the problem; Vega's pass count is.
- **Weak tests inflate the numbers.** The 475-712K Orion "passes" on Nov 1-2 were false positives on weak tests. Harden the tests before trusting any pass.

### What changes when you edit something
| Edit | Effect on runs | Effect on checks |
|---|---|---|
| Description | every run goes stale; Re-evaluation is no longer possible | TPQ, SQ, TQ and RH go stale |
| Solution | rollouts go back to pending | SQ goes stale |
| Tests only | old runs are re-graded by Re-evaluation; the batch survives | SQ stays valid |
| Pushing the exact old content back | the old batch counts again | every check goes stale |

**Takeaway:** once a batch lands in the window, fix Solution Quality and Test Quality findings with test and solution changes only. Leave the description alone.

### Dial lessons
- A hint aimed at a trap that only Orion fails can raise Orion without moving Vega. A hint on a trap both models fail (here, index growth) can push Vega to 2/4.
- One trap that blocks every Orion run (here, indexes that grew past one leaf: 24 of 25 Orion runs failed it) makes Orion's count all-or-nothing. Spread the difficulty across several traps.
- Before editing the description, replay the proposed hint on the runs you already have. Count which runs would flip, for each model, before you touch it.

## 3. Solution Quality: what it finds and how to answer it

**What it finds.** Solution Quality runs the reference on realistic inputs the hidden tests skip, and finds real reference bugs. Here it found three, all blocking:
- a revert whose target is a dropped revision, which broke node lookups under INCREMENTAL and SLIDING versioning;
- a HOT index leaf combined from several fragments that kept the newest dropped fragment's header revision ("HOT structural corruption");
- a CAS index that grew before bulk inserts and then broke under the delta versionings.

**Stress the reference before uploading.** A seeded random-history probe catches this whole class at once. Use about 24 seeds, mixing inserts, removals, value changes and reverts, with indexes on, every drop point, and every versioning type. On the uploaded solution it caught 12 of 24 seeds.

**Validate each finding before fixing it:**
1. Write a probe that reproduces the finding on the reference.
2. Run the same probe on the passing agent runs. If they are correct and the reference is not, the finding is a real reference bug.
3. Fix the reference.
4. Add a hidden test that the old reference fails and every passing run passes, so the true positive is kept.
5. Confirm the space and size results stay byte-identical where the fix should not change them.

**Non-blocking notes that came back, and the answers that cleared them:**
- **Repeated helper logic** (14 copies of `Math.max(1, oldest)`): replaced by one method on the public interface.
- **Allocation in a hot path** (a capturing lambda on every lookup): return early before building it.
- **Long work under the global monitor:** mark the resource and run the rewrite outside the lock. Opening, removing or dropping the resource refuses while it is marked, and `close()` waits.
- **A derived value inferred from offsets:** persist it in its own file, written crash-safely before the commit point.
- **Missing documentation for new on-disk state:** update `docs/DISK_FORMAT.md` and add a `CHANGELOG.md` entry.
- **I/O loops that can spin on zero progress:** throw IOException instead.
- **Empty catch blocks:** add the failure as a suppressed exception.

**Spotless on files that already had formatting debt** came back every round as a note. Formatting whole files would have grown the patch from 2,992 to 4,064 lines. Instead I formatted new files and files that were clean at base, and in the 11 debt files only the hunks that overlap our own lines. The note stayed but never blocked.

## 4. Test Quality: what it finds and how to answer it

**Blocking findings are coverage gaps**, each one proven by a broken implementation that passes the whole suite. Answer every one the same way:
1. Write that broken implementation as a mutant, and confirm it passes the current suite.
2. Add the test, and confirm the mutant now fails exactly that test.
3. Confirm the reference passes, the passing agent runs still pass, and the suite without the solution fails every method.

The gaps found here, each closed with one test:
- the newest-before-cut change file left on disk (an off-by-one);
- `truncateTo(oldest)` after a drop;
- `getHistory(n)` with a count between what remains and the newest revision;
- `jn:last-existing` on a field last written in a dropped revision;
- a node removed before the cut still showing history;
- an index catalogue left on disk;
- an interrupted drop (the crash-recovery test);
- a session opened while a drop runs.

**Concurrency tests (failed twice before they passed):**
- **Synchronize on observable state, never on timing or stack frames.** Waiting until the drop thread's stack was inside the method let the session open first in some runs. That run took a lenient "refused, nothing changed" branch that a no-check mutant also passes. The platform ran the class 13 times and caught it in 1. My 5/5 local result was luck.
- **What fixed it:** take a snapshot of the database directory (each file's identity, size and modification time), start the drop, wait for the first change, then ask for the session. Assert strictly on every run, with no either-branch acceptance.
- **Remaining notes** (non-blocking, accepted):
  - prefer `@Timeout` over a hand-rolled deadline;
  - poll at about 1 ms instead of 50 µs;
  - join or interrupt the worker thread in a `finally` block;
  - keep constants at the top of the class.

  Apply all four up front next time.

**Crash tests:**
- Run the child JVM with the test JVM's own flags, minus heap sizes and agents, plus `-Xmx512m`.
- Have the child print a ready line and wait on stdin, and send its output to a file.
- Bound every wait, and call `destroyForcibly` in a `finally` block.
- Kill the child on storage-file change events, not at percentages of a measured run.
- Expect a lasting non-blocking note about wall-clock kill points. It cannot go away without a test hook in the solution.

**Don't over-pin:**
- Asserting a file name (`1.xml` is gone) was flagged. Asserting the same file count after two add-an-index-then-drop rounds was accepted.
- When the description names no exception type, accept any RuntimeException as a refusal, but rethrow NullPointerException, ClassCastException, IndexOutOfBoundsException and ArithmeticException.
- If one agent's valid reading differs from yours (a timestamp range that starts before the oldest revision was clamped), drop that assertion.

**Javadocs and comments:**
- Describe the behaviour being checked. Never narrate how broken code fails ("A missing bound check accepts ... here"); this was flagged three rounds in a row.
- Banners name the topic of the section, not the method used ("one seam at a time").

**Harness:**
- Every test.sh run on the platform has a 10-minute cap, and the cold base run is the slowest. Keep the base run under about 450 s. Never add a module compile (the REST/Kotlin module, for example) to the baseline; build it only in the new run.
- Include the repo's work-budget tests in the base selection.

## 5. Process lessons
- **Check order:**
  1. Verify Solution, Solution Quality, Test Quality, stopping at the first FAIL.
  2. Prechecks.
  3. Verify Tests, Verify Flakiness, Task Prompt Quality and Reward Hacking.
  4. Scope Gate.
  5. Stop. The owner runs the models.
- **Use one flow driver per problem.** On Windows, TaskStop kills only the wrapper shell, and the bash script keeps triggering checks. After a TaskStop, list the processes whose command line matches the script, and kill them.
- **Time zones:** the CLI reports times in UTC; the platform pages show local time (UTC+2).
- **CRLF in fresh trees:** a fresh `git init` tree inherits `core.autocrlf=true`. Set it to false and strip CR before generating a patch, or the blob hashes drift.
- **test.sh mode:** keep `new file mode 100755` for test.sh in test.patch.
- **Notes that were validated and accepted** don't need another upload once SQ and TQ pass. Every patch change means re-running the checks.
