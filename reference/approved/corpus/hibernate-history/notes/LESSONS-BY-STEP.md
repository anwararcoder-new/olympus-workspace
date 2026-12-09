# Lessons by step

Each lesson sits under the step where it bites, so that a session reads it at the moment it acts. We once filed
lessons by the day we learned them, and then a session had to remember that a lesson existed before it could find it.
That failed again and again. Keep at most about eight lines per step. When a step proves a line wrong, correct it the
same hour. A line that a script can check belongs in the script, not here.

## 1. The card: before a draft exists
1. **The six questions, answered in writing.** A "no" on G1 or G2 stops the card unless you can write down why this
   one is different.
   - **G1, the answer key.** Which behaviour that already runs in the repo defines the expected result? Name the file,
     the mode or the path. Words alone, yours or the docs', are not a key.
   - **G2, closed.** Write the promise as a small table of surfaces by modes. Every cell gets a test, and anything
     outside the table is named as out of scope in the text. An open promise ("every mapping", "the way a browser
     does") cannot be covered: the judge finds a wrong solution that passes.
   - **G3, deep.** The core sits where a search for the request's nouns does not land, and several surfaces use it.
   - **G4, the miss.** Name three wrong solutions a strong agent is likely to ship, and for each the sentence and the
     test that fail it. Then try to write one wrong solution that passes every planned test. If you can, a family is
     missing.
   - **G5, families.** Five to eight, one sentence each, at most about ten asks. One family alone gave Orion 10 solves
     in 20 runs. Fifty tests resting on one sentence made "nobody solves" the main risk.
   - **G6, allowed and new.** The repo box rules (see PLATFORM-AS-MEASURED.md), the count of tasks others already hold
     on the repo, the licence, and not a near-variant of an accepted task.
2. **Where good cards come from.** In the card that passed all six, the expected values are PRODUCED BY THE REPO
   while the test runs. Three places where that happens:
   - a new operation that must equal a sequence of existing ones without their side effects (a move that reads like a
     delete plus a create, but keeps versions and owners);
   - a second door (async, bulk, streaming, per property) that must answer exactly what the existing door answers;
   - a writer whose output the repo's own reader returns unchanged, or an undo that restores earlier reads.

   Depth comes from the layers one operation crosses (client, wire, server pipeline, store, recovery).
3. **Size of the answer key.** Count the conditional lines of the least fix, one row each. A key of about 30 rows was
   fine. One of about 300 parked after four Test Quality failures, because its expected answers came from outside the
   repo.
4. **Length on paper ranks cards; it does not decide them.** We measure function bodies and neighbour files of the
   least fix. Under about 800 changed main-code lines a card tends to read short. But an accepted task measured only
   0.8 KB of bodies, so no paper line parks a card on its own.
5. **Search your own records first** (kills, lanes, notes) for the repo and the feature. One idea was dropped, picked
   again four days later, and stopped again for the same reason.
6. **The repo's own agent files.** A repo whose AGENTS.md (or similar) tells AI agents to stop, disclose or refuse is
   a park. Never add such a file yourself: that is a planted instruction.
7. **Famous repos are neither needed nor safe.** 500 stars are enough, depth is what counts, and famous repos are where
   others already hold tasks.

## 2. The skeleton
1. A skeleton is a COMPLETE draft with placeholder content: all four fields, a test.sh, and test files with a random
   hash in their names. Scope and the prompt check stay disabled while any precheck item fails.
2. Order: prechecks, Scope, ONE image build, the prompt check. A text check refuses to start without a current image
   for the saved Dockerfile.
3. Nothing that judges a solution is pressed on a sketch: no Verify, no Solution Quality, no Reward Hacking, no Test
   Quality, no run.
4. Scope on a sketch gives its overlap numbers as a floor. An upstream rejection, a public solution, a repo-goal
   conflict or a named twin task means stop, before anything is built.
5. A solution patch byte-identical to one in another draft of yours, archived ones included, fails the plagiarism
   item. An old draft also refuses edits once it is archived, so empty it BEFORE you archive it.

## 3. The text (task description)
1. **The AI-writing flag** (prompt check majors marked ai_generated, "too prescriptive", "write it like how you would
   prompt an LLM"):
   - The score reads the WHOLE text. A new opening sentence never clears it: the flag just moves to the next window.
   - What cleared it for us: a text that had already passed, edited minimally; or the repo's own javadoc or issue
     words, plus 3 to 6 lines of REAL output from the base build, plus short plain prose.
   - Write prose, not bullets. Say what the output shows, not how the code should do it. No reconstructed source line
     that the tests do not use.
   - One task was parked after 7 such failures in a row. After a second failure, change the method, not the wording.
   - Write it in your own natural words. Tricks to fool the check are out, and they also fail.
2. **The requirement count** is the judge's own and noisy near its line. The same bytes failed and then passed three
   minutes apart. Neither word count nor our own hand count predicts it. FORM lowers it: one narrative paragraph, one
   general rule per family, at most one bound. A count failure with 0 majors gets ONE re-press on the same bytes
   before any edit. Two failures mean restructure the form; never press a third time.
3. **The crossing table.** One row per clause, set against the reference's read and write paths and base's cases,
   across every mode the task names. A row where the reference does not do what the words say means stop: fix the
   reference or the words before any save.
4. **An open clause meets every path of BASE.** A clause that says "reads", "writes" or "the same way" without naming
   a path is checked against every path of base that does that thing (by id, by several ids, by a query, lazy and
   eager loads, refresh), and the default mapping and the commonest call come first. One check failed on exactly the
   commonest read, which no row had covered.
5. **Write each clause in the code's own words.** A clause phrased from base's point of view ("no row yet") promised
   a case the reference never handled, and Solution Quality read it wide.
6. **The text comes first and is then left alone.** Three accepted tasks we studied had 218 to 327 words. A late
   repair of a text failed three presses out of three on one of our tasks.

## 4. The build: tests and reference
1. **Every new test fails on base**, for something the text states. A guard that is green on base cannot be its own
   test case; it rides as an assertion inside a test that is red on base.
2. **No test depends on a build switch, on timing or on order.** Read the build's test switches (assertions, parallel
   runs, forks) before you write the first test.
3. **Expected values are produced by base while the test runs, never typed by you.**
4. **A blind read of the text.** A second session that has seen nothing else lists what it would build from the text
   alone. Whatever the tests need and that list lacks goes into the words, or the test goes. An item the reader marks
   UNSURE stays only as a named, counted risk. Sixteen words that named no shape sank Orion 4 runs of 4.
5. **A fix that a scratch test finds becomes a hidden test in the same save.**
6. **The runner's per-class count table**, if your test.sh has one, must equal the real counts. A test added to a
   shared base class changes the count of EVERY subclass. Verify Tests on base cannot see a wrong count, because
   every new row fails there anyway. We lost one Verify Solution run on 9 such rows.
7. **Mutants of your own reference** prove a guard: break one line, and the guard must go red.

## 5. The save
1. **The whole family.** A check names ONE member per round. List every member from the code, not from the finding,
   and fix all of them in this save. Before the FIRST press of a judge check, list its search space yourself: the
   families for Solution Quality, and the branch-to-test map for Test Quality.
2. **The branch-to-test map.** Each behaviour branch of the reference gets the test that pins it, or OUT with a
   measured reason. One task failed Test Quality on two branches that no test pinned and that had no map.
3. **The runner, twice.** If test.sh changed, or this is the first Reward Hacking press, the author sweeps the runner
   and a second reader sweeps it again, cold.
4. **Price what the save makes stale** (see PLATFORM-AS-MEASURED.md, section 4) and read the running checks first.
   ONE save carries everything a round needs, because a second save pays the stale price twice.
5. **A version that holds runs is frozen.** Its text and Dockerfile never change.
6. **Freeze the exact bytes** (a file named by its checksum, read-only) before a second reader reads them, and save
   exactly those bytes. Edit after the hand-over and you save something nobody read.

## 6. When a check fails
1. **First question: did we already know this rule?** Search the notes for the finding's nouns. If we knew it, fix the
   guard (the script, or this page) the same hour, not only the task.
2. **Read the red against the WORDS of the request** before your own tests. Never park a task on your own measure
   when the text is looser than your measure.
3. **Save the verdict before pressing again.** The page keeps only the latest job.
4. **An errored check is still charged.** Re-run it from the card.
5. **Be skeptical of the judges** (they are models), but never submit with a valid finding open.
6. **Before the fix round's save on a task that already has a batch,** read that batch's patches (solving rows first)
   for families your reference lacks.

## 7. The batch
1. Exactly 4 Orion + 4 Vega, once every check passes, on the UNLOCKED version. Dry run first. Never fill the solver mix
   and the configs in the same call.
2. On a card that may read short, buy ONE Orion first and look at its length before the rest.
3. Write your predictions before the purchase (solves, shortest Orion length, Vega solve) and score them after.
4. The bar's numbers come from the live page, never from memory.
5. Read a batch BY FAMILY. If every family was solved by SOME run, state what sank the better model as clauses, and
   keep every test.
6. Before the purchase, list the named risks (blind-read UNSURE items) by family. A family that sinks every reader must
   be within reach of at least ONE of the two models, or the batch buys only failures.
7. A run that died on the platform's side (early termination, API failure) gets one replacement, and an appeal for its
   tokens.

## 8. The end game: the rows are in
1. Count working rows from the readiness panel, not from each row's flag. A working row is completed, graded, not
   stale, not scratched, and its fault is not infrastructure.
2. Check which road you are on (PLATFORM-AS-MEASURED.md, section 1). Neither road means no Trial QA.
3. **Read every passing row's tree before any press.** A pass you know to be wrong means no Trial QA and no submit.
   One of our solves was ruled a false pass.
4. Each failing row's family must be named in the text, or be a regression of base. A family that is neither is a
   fair-task risk at Trial QA.

## 9. Trial QA
1. Before the press: a fresh read. All seven checks pass and are current, every run line passes, and the button's
   price matches the plan.
2. It takes 20 to 120 minutes (ours: 73 minutes for 16 rows, 89 for 8). Buy, save and edit nothing while it runs.
3. A failed Trial QA rewrites the row verdicts. A rejected pass becomes a false pass, and "Fair task" then fails.
   Contributors cannot contest it.
4. On a fail: save the verdict, sort each finding as a reference fault, a missing test or an unfair test, and run ONE
   fix round. A second failure of the same judge stops the lane.
5. A pass that "could not review every rollout" can be pressed again for free before the submit.

## 10. The submit
1. Ready means the submit flag is true and every readiness row passes or warns. There is no lock row and no "skip
   review" box any more.
2. The submit sends the LATEST version. So: no new version, save or edit between the last read and the click.
3. One click, on the Olympus lane, on the "Ready" badge. A failed submit can be silent: if the dialog stays open, do
   not click again. Read the draft's state first.
4. After the click, change nothing. Editing a pending submission cancels it.

## 11. Any new kind of step
1. Search the notes and the owner's past decisions first. A decision already on record is not an open question.
2. List the step's preconditions from the facts register. Never pay on a mechanic you only inferred. One plan left out
   an image build that two facts lines named.
3. **A changed road takes its guards along.** List every check the old way enforced and say where each one sits now.
   A test-name lint guarded the old upload command, and nothing called it on the new path for five days.
4. Predictions before, scores after. A false prediction puts its lesson into a script or this page the same hour.

## 12. Added on 24 November (each belongs at the step it names)
- **Card.** Start the hunt from the issue tracker: features that the maintainers filed themselves. About 50 probes that
  started from the code gave nothing worth keeping. Then search your own records and claims for the ticket before you
  keep it. One of our keepers was a ticket we had already parked.
- **Card.** Count the least fix on paper before any build. A change that adds one path on one layer reads short (about
  136K), whatever its size. Long runs come from a change that has to rework a second layer.
- **Probe.** Give the probe a sketch plus the smallest honest test file. With no test patch, prechecks charge 0.5 and
  skip the two novelty items.
- **Probe.** A "similar idea" rating passes, but when most older tasks on the host rate "similar idea", drop the card.
  It adds little, and it carries a risk no check prices.
- **Text.** Write WHAT must hold (the goal, the behaviour a user sees, the public names a test calls, the limits),
  never HOW. Staff confirmed on 24 November that a text which hands over the method keeps runs short.
- **Text.** A rule paragraph that lists implementation cases draws the AI-writing flag as "too prescriptive". Rewording
  it rarely clears the flag. The levers with field evidence are the issue reporter's own words, quoted, or a narrower
  promise, which means cutting the same families from the text AND the tests.
- **Tests.** When the fix has a row-by-row fallback (bulk update or delete, batch writes, N+1 reads), add ONE many-row
  case that asserts a bounded statement count, and prove it red on a row-by-row version first. Trial QA flagged this
  on our accepted task.
- **Tests.** When a symptom comes from several layers, measure each layer's fix ALONE. On one task, three layers each
  fixed 1 of 16 cases on its own.
- **Batch.** Write what you will do on each outcome BEFORE the batch, then do exactly that. One batch solved on Vega but
  had an Orion run 14K under the line. Our rule said no Trial QA on a batch that misses the bar, and that saved the
  press.
- **Batch.** A run can end "failed" on the platform's side, and a cancelled row is scratched. Count the runs you
  bought, not only the ones that completed.
- **Submit.** The dialog now has a card button for the Olympus lane. After the click the page reads "verifying", and the
  task submits itself when that passes.
- **Fleet.** Install onto a live script by writing a tmp file in the same folder and renaming it over the old one. GNU
  `install` and `cp` write into the old file in place, and a running shell can then read half of each version.
