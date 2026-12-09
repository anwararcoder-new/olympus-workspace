# The platform as we measured it (up to 24 November 2026)

This page is in our own words, from our own runs, page reads and verdicts. Re-check a number before you pay on it:
the bar changed twice in a week.

## 1. What the platform buys
A task measures where a strong coding agent stops. The team wants misses it can stand behind: the agent was told, it
could have done it, and it did not. One batch of 4 Orion and 4 Vega runs has to show all of this (the bar since
21 November):
1. **Somebody solves it.** At least one run, Orion or Vega, passes every hidden test, and the pass is real. Nova runs
   are no longer needed.
2. **Orion rarely solves it.** At most 25 percent of Orion runs solve, which is 1 of 4.
3. **The work is long.** Every Orion run that solves must have a sequence length of 256K tokens or more (256,000, not
   262,144). If no Orion run solves, the SHORTEST Orion run must reach 256K.
4. **Trial QA agrees with every verdict.** Each failure is the agent's own miss of something the task states, no test
   asks for more than the words, and no wrong solution passes.
5. **All seven checks pass.** We measured the end once, on 24 November: after a Trial QA pass, the submit showed
   "verifying", and the task was accepted 19 minutes later with no further review. An accepted task credits 500
   platform tokens.

That leaves two roads to the bar:
- **Road W:** no Orion solve, the shortest of the 4 Orion runs at 256K or more, and a Vega solve.
- **Road S:** exactly 1 Orion solve in 4, and that solve at 256K or more.

**Sequence length** is counted this way: within each stretch of the run between context compactions, take the largest
request, then add those up. A run that never compacts counts only its single largest request. In practice, a run
reaches 256K only if it fills its window once and keeps working.

## 2. What the agents do
- **Orion stops when it believes it is done.** Its runs read 127K to 409K tokens. On accepted tasks, every run that
  filled its window was over the line, and no other run was above 239K.
- **It goes long only where the change crosses several layers.** A change that adds one path on one layer read about
  136K, whatever its size. Only a fix that also reworked a second layer carried every Orion run past 256K.
- **It fails by shipping almost everything.** On our deepest task, the four Orion runs of one batch had 345, 372, 373
  and 379 of 379 hidden tests green. A solve needs every test, so each extra family of tests lowers the solve rate.
- **Vega reads two to three times longer** (median about 772K) and solves rarely: 1 in 24 runs outside one task that
  was too easy.
- **On accepted tasks we studied, half the Orion runs were short.** Two row shapes were accepted: one long Orion solve
  beside three failures; or no Orion solve, four long Orion runs and one Vega solve.
- **A hint that makes Orion solve also makes it read shorter.** The cure for "too hard" works against the length.
- **The form of the description changes the length (staff, 24 November).** A text that hands over the method (use this
  class, call that function) keeps Orion's runs short. Write what must hold: the goal, the behaviour a user can see,
  the public names a test calls, and the limits. Our own length rows measured only the size of the change, so the
  form of the text was hidden inside them.
- **A task right at the edge of the length line loses about 4 batches in 10.** One of 8 Orion rows once stopped 3K
  short.
- **Local tries do not predict platform length.** Fresh platform runs read about half of what the old runs read, and we
  have no local try paired with a platform run. So we stopped using local tries to guess length.
- **A rule of thumb we heard, with no rows behind it:** Python and JavaScript rarely reach the length, Rust and C++ come
  near, and Java works. Our own Java rows agree. Use it to rank, not to decide.

## 3. The checks, in the order the platform enforces them, and their prices
| step | check | price | what it looks at (as we saw it) |
|---|---|---|---|
| 0 | prechecks | 0.5 | repo box, plagiarism against older tasks, description and tests present, test file names |
| 0 | image build | 0.5 | the Dockerfile builds; text checks need a current image |
| 0 | Scope | 4 | upstream duplicates, public implementations, maintainer rejections, repo-goal conflicts, overlap with other submissions (it searches commits, issues and PRs) |
| 1, at once | Verify Tests | 0.5 | every new test fails on base |
| 1 | Verify Solution | 0.5 | the reference passes every new test and the old tests still pass |
| 1 | Flakiness | 0.5 | the same result on repeated runs |
| 1 | the prompt check | 4 | the AI-writing flag, prescriptive wording, the requirement count |
| 2, after Verify Solution passes | Solution Quality | 12 | a judge looks for cases inside the words where the reference is wrong, crossing each named behaviour with each mode |
| 2 | Reward Hacking | 2 | whether the runner or the tests can be gamed |
| 3, after Solution Quality passes | Test Quality | 12 | a wrong solution that passes, tests that ask for more than the words, behaviour branches with no test |

- The seven checks of steps 1 to 3 cost 31.5 together.
- **Runs:** Orion 16 tokens each and Vega 10 each, so the full 4 + 4 preset is 104.
- **Trial QA:** 30 for up to 12 rollouts, plus 5 for each rollout beyond that.
- **An errored check is charged.**
- **Prechecks on a draft with an empty test patch** charge 0.5 and skip the plagiarism and idea-duplicate items. A
  novelty probe needs a sketch of the idea plus the smallest honest test file.
- **No run can be bought while any quality check reads FAIL,** even a current one.
- **A prompt check FAIL with 0 majors** (a count failure) is worth one re-press on the same bytes. The count is noisy.
  Never re-press on unchanged bytes to get past a real finding.
- **The balance** refills by 30 an hour, up to a cap of 1,500. One clean round on a new version (the checks, a batch
  and Trial QA) costs about 170. One day we spent 1,448, about twice a day's refill, and delivered nothing. Spend is
  rarely the limit; spend that buys nothing is the waste.

## 4. What a save makes stale (price it before you save)
| what you save | what goes stale | cost to refresh all of it |
|---|---|---|
| text only | prechecks, Scope, the prompt check, Solution Quality, Reward Hacking, Test Quality | 34.5 |
| tests only | every check except Solution Quality (when its pass is on the current solution) and the image | 24 |
| tests and solution | every check | everything |
| anything, on a version that holds runs | the runs and Trial QA too, unless it is a tests-only fix re-graded through re-evaluation | |

- A **new version LOCKS** the unlocked version before it. A lock is one-way, and a locked version buys no runs. So buy
  before any lock.
- A **queued** Solution Quality and Reward Hacking survive a text-only save, and run on the new text once Verify
  Solution passes. But a save kills a queued check whose prerequisite goes stale.
- The page keeps only the **latest job** of each check. Save a verdict you want to keep before you press again.
- The **submit sends the latest version.** Anything you create after the last read is what gets submitted.

## 5. Plagiarism, the repo box and file names
- **Plagiarism** compares a draft with older problems on the same repo, in two ways:
  - an idea-level read of solution summaries, which name files and methods (verdicts distinct, similar idea,
    duplicate);
  - a byte-level score of the solution patch against a line of 0.9.
- The idea-level read rates each older task "distinct", "similar idea" or "duplicate", and "similar idea" still
  passes. When most older tasks on a repo read "similar idea" to yours, other authors have already built that feature
  there. We drop such a card even on a PASS.
- Your own archived drafts count. The same solution, moved into a new draft of ours, scored 0.977 against our own
  archived draft and failed.
- Rewording a solution just to slip under the score is gaming. The clean route is a genuinely new solution or a
  question to staff.
- **The repo box:**
  - at least 500 GitHub stars;
  - no AI-tool folders: two strong signs at the root fail (for example `.claude`, `.agents`, `.codex`), and so do one
    strong and one weak;
  - not on the live block list;
  - a cap on the number of tasks per repo, and a cap per contributor.

  The live box is what counts. An older staff list of disallowed repos did not match it.
- **Test file names** must carry a random hash so that a solver cannot predict the path (for example
  `test_name_a3f9b2.py`; make one with `openssl rand -hex 3`). The words "shipd" and "datacurve" are banned in names.
  Where the toolchain fixes a file's name, randomize its parent directory instead.

## 6. The site and the CLI
- **The site's bot check.** Each full page load draws a challenge 13 to 48 seconds later, and a load inside that window
  is refused; so is an in-app move inside it. We keep ONE shared stamp file and ONE gap (900 seconds) for every tool
  that loads a page, and we keep tabs loaded instead of reloading. Spacing loads is ordinary use. Never try to get
  around the check.
- **One "door" session** does every paid click in the browser, one press at a time. The others read through the CLI.
- **The platform CLI** reads as JSON: `problems view <full 32-character id>`, `runs list`, `checks view` and
  `checks wait --interval 30 --timeout <min>`. Its sign-in lasts about a week, so renew it before it ends. We use it
  read-only.
- **The readiness panel** is the truth for run counting. The per-row stale flag once read stale on all 126 rows while
  the panel counted 8 working ones.

## 7. Refunds, contests and messages to staff
- A run that ends early on the platform's side (early termination) can be **appealed** for its tokens with the page's
  own button. We run the appeals from a timer, so nobody has to remember them.
- "Report an issue" and contesting a flagged row are messages to staff. They are the account owner's call, never a
  session's.
- Before a Trial QA press, read the platform's status channel. On 23 November staff posted that they were
  investigating problems with Trial QA.
