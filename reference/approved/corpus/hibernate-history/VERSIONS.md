# One accepted task, version by version (raw history pack)

The task, by shape: a temporal capability across several storage layouts and write modes in a large Java ORM (a
feature request). It took 17 versions over 5.4 days, from the card (2026-11-18 21:08Z) to acceptance
(2026-11-24 07:04Z).

Files in this pack:
- TIMELINE.csv: 674 rows, one per event, oldest first. Each row has a row id (E0001...), the UTC time, the version,
  the kind, the outcome, the cost in tokens, the numbers and the findings (kind and severity only). The lesson column
  holds the ids (L01...) of the lessons below that the row gave.
- RUNS.csv: 136 agent run rows: Orion 63, Vega 53, Nova 20. Solved: 7 (Orion 4, Vega 3). 26 runs ended 'failed'
  (platform side), and 20 runs were auto refunded.
- VERSIONS.md: this file. One block per version: the change (by shape), the cause, the cost, what it showed, and
  the lessons it gave.

How to read the numbers:
- The cost is what our own token pool booked at each click: 2,971 tokens from card to acceptance. Platform refunds
  of failed runs are not subtracted. One Trial QA press was made on the page outside the pool, so its row carries the
  platform's own price.
- A press or buy row gets the newest version at that minute, so a few rows near a version change may belong to the
  version before. That is why the row ranges below overlap a little.
- 'check step 1/2/3' rows are chained presses that each start one group of checks. The check result rows show which
  checks came back.
- Each failed Trial QA rewrote the verdicts of the runs it reviewed. RUNS.csv shows the verdicts as they stand
  today.
- In RUNS.csv, 'tests passed / total' come from the run's saved report of the new tests. The field is empty when no
  report was saved. seq_k is the run's sequence length in thousands of tokens.
- Run outcome labels: PASS_* = solved. FAIL_MISSED_REQUIREMENT = ran but missed hidden cells. FAIL_VERIFIED = a fail
  confirmed by a later review. FAIL_FALSE_PASS = it passed the tests but the review found the task not done.
- The bar for this quest changed during the work. From 11-21 on it read: at least one solve by Orion or Vega in 4
  plus 4 runs, Orion solving 25 percent or less, and a long Orion run (256K tokens or more) where Orion solves.

What the pack leaves out, on purpose: the task text, tests, solution, file paths, test names, diffs, reviewer or
grader wording, transcripts, every id, every name and the payout. The platform's rules keep those private.

---

## v0 (made 11-17 for another of our tasks)
The draft was reused. v0 and the empty v1 were made before this card existed. Nothing in them is part of this task.

## v1 (content written 11-18 21:13Z; rows E0002 to E0124; cost 239)
- Change: the first full packet (task text, hidden tests, reference solution, image recipe) went into the reused
  draft's open version.
- Cause: the card was kept after a 0.5 token novelty probe (prechecks).
- What it showed: prechecks failed 4 times while the packet was still incomplete, Fairness failed once and Solution
  Quality failed once (one blocking 'wrong output'); all passed after fixes. The first full evaluation was 12 runs
  (Nova, Orion and Vega, 4 each): 0 of 12 solved. Orion's runs were 216K to 323K long; the 4 Nova runs hit the
  solver time limit and 2 Vega runs died on the platform side.
- Lessons:
  - L01: the reviewer runs the cases your text names against your reference. A blocking 'wrong output' on our own
    reference is our bug, not the reviewer's. Fix the reference first.

## v2 (11-19 14:22Z; E0063 to E0097; cost 143)
- Change: text only (the task prompt rewritten).
- Cause: v1's Solution Quality finding, plus a plan to state the scope better.
- What it showed: the prompt check failed once, then passed. Solution Quality failed once, then passed. Orion 0 of 4
  (339K to 389K).
- Lessons:
  - L02: once the text names a behaviour, the reviewer crosses it with every configuration the text names, and
    found a crash in a combination we never ran. Before a save, run every named behaviour under every named
    configuration on the reference.

## v3 (11-19 19:02Z; E0098 to E0168; cost 259.5)
- Change: the reference fix and the tests (wider coverage of neighbouring cases).
- Cause: v2's Solution Quality crash.
- What it showed: the prompt check failed twice, Solution Quality once and Fairness once (a test asked more than
  the text said); all passed after fixes. Orion 0 of 8 (228K to 367K).

## v4 (11-19 23:30Z; E0169 to E0217; cost 182.5)
- Change: text only, naming one hard part outright.
- Cause: 0 of 12 Orion solves on v2 and v3, below the bar's one solve.
- What it showed: the prompt check failed 6 times (AI-written style flags) before one pass; Fairness failed once,
  then passed. Orion 3 of 4 solved, all short (206K to 341K, 31 to 42 minutes): naming the hard part made it easy.
- Lessons:
  - L03: a save ends only a check that is still QUEUED. Two checks that had already started ran on the old text and
    were charged anyway. Read what is running before you save.
  - L04: naming one member of a coupled pair cleared both members for the solver. One sentence moved Orion from 0
    of 4 to 3 of 4.

## v5 (11-20 03:16Z; E0218 to E0284; cost 233.5)
- Change: tests and reference. Two more hard members, and the test count grew to over 400 (every new cell red on
  base).
- Cause: v4 was too easy.
- What it showed: Orion 0 of 8 (344K to 386K), Vega 0 of 4 (all 4 died on the platform side). Three Orion runs were
  never graded (a grader error on the platform side). Solution Quality failed once (a new promise hid a fault in
  our reference), then passed.
- Lessons:
  - L05: a pair of cells red in every Orion patch was a fault of the plain library on base, not a hard hurdle. Run
    the same mapping without the feature on base before you count a cell as hard.
  - L06: a new promise that a wrong write is still refused hid a fault in our own fix. Cross every write path, and
    compare with the same mapping without the feature.
  - L07: runs can finish and never be graded. Count them as their own kind. They are neither solves nor fails.

## v6 (11-20 09:46Z; E0259 to E0311; cost 244.5)
- Change: none in the files. It is a new version of v5, made to buy a fresh batch.
- Cause: the buy plan (Orion first, Vega next).
- What it showed: the prompt check failed once, then passed. Orion 0 of 8 (241K to 387K), Vega 0 of 4, Nova 0 of
  4. The 4 Nova runs hit the solver time limit and 3 Vega runs died on the platform side.
- Lessons:
  - L08: rows the platform marks as infra faults never count toward the run rule. Leave them out of the census
    and the bar.

## v7 (11-20 13:58Z; E0290 to E0333; cost 204)
- Change: tests (one new cell family in a shared abstract test class) plus a small reference fix.
- Cause: the v5 and v6 readings showed one family that no run met and our text did not cover.
- What it showed: the prompt check failed once, then passed. Orion 1 of 4 (361K, a long solve, 42 minutes), Vega 0
  of 8 (6 died on the platform side), Nova 0 of 4. One Vega run took about 250 minutes.
- Lessons:
  - L10: a new cell in an abstract test class runs in every concrete configuration. It was red on base in one
    configuration and green in another. Run each new cell on base in each configuration.
  - L09: a rule of the form 'when X ends, do Y' needs a time limit. When X is 20 minutes past its expected end, say
    so instead of waiting.
  - L11 (our length model, built from the Orion runs of this task and others): Orion's sequence length is about
    69K + 1.16 x what it read, and 256K means one compaction. Builds, test count and reference size do not move it.

## v8 (11-20 20:27Z; E0325 to E0343; cost 80)
- Change: none. It is a byte copy of v7, made on the page to run more Vega.
- What it showed: Vega 0 of 8. Five of the eight runs died on the platform side.
- Lessons:
  - L25: Vega's deaths on this task were out of memory. The repo's own build fills the sandbox's 16 GiB, and staff
    confirmed it. A memory cap in the runner script is part of the task.

## v9 (11-20 20:42Z; E0327; cost 0)
- Change: one test comment line, made to read a free re-evaluation offer.
- What it showed: no runs and no checks. It was locked and left.

## v10 (11-20 20:50Z; E0329 to E0358; cost 136)
- Change: none. An unedited copy of v7, made the working version.
- What it showed: Nova 0 of 8, Vega 0 of 3 (all 3 died on the platform side). The first Trial QA (cost 50, 9
  working runs) FAILED: 1 critical, 4 high and 1 medium, all in the tests.
- Lessons:
  - L12: a failed Trial QA rewrites the verdict of every run it reviewed. Runs it calls false passes then fail the
    'fair task' line.

## v11 (11-21 16:30Z; E0359 to E0393; cost 87)
- Change: tests and reference, text kept.
- Cause: the Trial QA items.
- What it showed: the solution check passed. Solution Quality failed twice, on the first query written in our own
  text: the fault was in our reference and in the only passing run, and our hidden cell ran a variant that hid it.
  There were no runs: a free re-evaluation was offered (9 stored runs, 43 tokens) and declined until the reference
  held.
- Lessons:
  - L13: every code example in the text must run, word for word, as a hidden cell. A yardstick must not depend on
    the reference or on a passing run.
  - L14: a re-evaluation grades stored patches against new tests. Replay those stored patches in the lab first (cost
    0, same answer), and count every row bought on the same text, not only the ones you replayed.

## v12 (11-22 01:48Z; E0394 to E0427; cost 80)
- Change: text, tests and reference. It was made from the locked v10.
- What it showed: the prompt check failed twice, then passed. Solution Quality failed once, then passed. No runs.

## v13 (11-22 05:36Z; E0428 to E0443; cost 152)
- Change: none. A copy of v12.
- Cause: v12 had been locked before its batch, and a locked version refuses every run buy (bare server error,
  charged 0).
- What it showed: Orion 0 of 7 (325K to 404K), Vega 0 of 4.
- Lessons:
  - L15: a lock is one way. Buy the batch BEFORE you lock. The recovery is a free new version.

## v14 (11-22 09:05Z; E0444 to E0536; cost 278.5)
- Change: text only, to state the families that no run met.
- What it showed: the prompt check failed 14 times, mostly on the requirement count with 0 majors, and passed only
  after the text changed form. Fairness failed once, then passed. The second Trial QA (cost 30, 8 working runs)
  FAILED with 38 blocking items in the tests. Orion 0 of 4 (347K to 372K), Vega 0 of 4.
- Lessons:
  - L16: the prompt check counts requirements by FORM (lists, separate asks), not by our own count. Identical
    re-presses never flipped a count block, and a re-press only helps on a 0-major fail.
  - L17: read each red cell against the text's words. A cell that asks more than the words say is blocking, and the
    owner overruled a park that rested on such a cell: that is our fault, not the task's.

## v15 (11-22 22:55Z; E0537 to E0558; cost 140)
- Change: tests and runner script, reference kept. The runner was closed: a hole let an added file through by a
  substring match.
- Cause: v14's Trial QA items, and a second reader's review of the runner.
- What it showed: every check passed. Orion 0 of 4 (322K to 358K), Vega 0 of 4. Every test family was solved by
  SOME run, but no single run solved all of them.
- Lessons:
  - L18: match the runner's own test list by exact path, never by substring. A new shared test file must be on that
    list or the runner drops it.
  - L19: read a batch BY FAMILY. Vega, the model that had to solve, sank on two families the text covered thinly or
    not at all. State exactly those as clauses.

## v16 (11-23 03:56Z; E0559 to E0586; cost 161)
- Change: text only (those families stated as clauses).
- What it showed: the prompt check passed. Solution Quality failed once: a new clause, written from base's point of
  view, covered a case the reference never handled. Vega 1 of 4 solved, long (845K, 112 minutes). Orion 0 of 4
  (242K to 337K).
- Lessons:
  - L20: write each new clause in the words of the hidden cell that pins it, and cross it with the reference before
    you save.
  - L21: a text that states WHAT must hold for each family moved Vega from 0 of 4 to 1 of 4 without making Orion
    short.

## v17 (11-23 10:07Z; E0587 to E0674; cost 350.5) ACCEPTED
- Change: text, tests and reference (the v16 finding fixed, the runner's memory cap kept).
- What it showed: the solution check failed once and Solution Quality 4 times on one valid case family, then both
  passed. Vega 2 of 6 solved (854K in 88 minutes and 1,427K in 162 minutes), Orion 0 of 4 (327K to 357K). The
  third Trial QA (cost 30) PASSED with 0 blocking items and 1 low 'missing coverage' note on the tests. Submitted
  11-24 06:45Z, accepted 07:04Z.
- Lessons:
  - L22: an open clause in the text never met one of base's load paths. Cross every open clause with every base
    path, and read the solving runs' patches for any case they handle and you do not.
  - L23: a run row can END as 'failed', so a census that counts only 'completed' as ended treats a dead run as still
    running. Count the ended set.
  - L24: the Trial QA note was that tests touching only a few rows let a slow per-row implementation pass. Pin a
    bounded statement count when the text promises set-based writes.

## The arc in one paragraph
The first 12 runs gave 0 solves. One naming sentence made the task too easy (v4, Orion 3 of 4). Adding hard
members made it too hard (v5 to v15: Orion 1 solve in 35 runs, Vega 0 in 39). Two Trial QA rounds failed on tests
that asked more than the words said. What finally passed was a text that states WHAT must hold for each family the
strong model sank on (v16, v17), a reference crossed with every clause, and tests that ask exactly what the text
says.
