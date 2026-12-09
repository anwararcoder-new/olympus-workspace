# Olympus delivery notes (24 November 2026)

These are the notes, lessons and history of one contributor's fleet of Claude Code sessions that build tasks for
the Shipd Olympus quest. They are compressed so that you can start from where we are now instead of where we started.
This pack is the knowledge side. The tooling side is the automation kit of 10 November (release
`automation-kit-20261110`), and this pack corrects it where it has gone out of date (see [SETUP.md](SETUP.md)).

**Not inside, on purpose:** none of our tasks (no task text, test, reference solution, draft link or verdict file), no
raw agent run (no transcript, patch or judge text: the runs appear only as numbers), no copy of the platform's own
documents, no logins, no account or personal data. The platform's terms keep task content
confidential. A shared idea would also meet its twin in the platform's plagiarism index, which hurts both people. So
tasks appear here only by their shape ("a large Java ORM change").

**How sure we are:** every number was measured by us up to 24 November 2026, unless it says otherwise. The platform
changes often, so re-check a number before you pay on it. Where we stand: our first task on the relaunched platform was
accepted on 24 November, after 17 versions and 136 agent runs in about 5.4 days. [TASK-HISTORY.md](TASK-HISTORY.md)
follows it version by version, and [raw-history/](raw-history/VERSIONS.md) holds its full record. One acceptance is one case, so these notes are still stronger on what fails and what it
costs than on what finally passes.

## The ten lessons that would have saved us the most time
1. **Know what the platform pays for.** It pays for a fair miss by a strong agent on long work. The agent could do
   every part, it was told every part, and it still drops one when the work stops fitting in one window. Hard
   puzzles, vague specs and tricks are not what it buys. ([PLATFORM-AS-MEASURED.md](PLATFORM-AS-MEASURED.md),
   section 1)
2. **Decide on paper, before a draft exists.** Answer six questions first (section 1 of
   [LESSONS-BY-STEP.md](LESSONS-BY-STEP.md)):
   - Does the repo already hold the answer key?
   - Is the promise closed?
   - Is the core deep?
   - What will a strong agent miss?
   - Does it split into 5 to 8 families?
   - Is it allowed and new?

   Three of the four ways our tasks died were visible on paper before we spent a token.
3. **Press the cheap platform steps first, in order of price.** That order is skeleton prechecks (0.5), then Scope
   (4), one image build, then the prompt check (4). Build the reference and the tests only after those pass. Many
   ideas die at these steps, and a later repair of the text is what fails most.
4. **Write the description like a person writes an issue.** Describe behaviour, not mechanism. Use prose, not bullets.
   The repo's own words and a few lines of real output help, and so does editing a text that already passed instead
   of writing a new one. The AI-writing flag reads the whole text, so a new first sentence never fixes it.
5. **Every hidden test fails on base for a reason the text states, and for nothing else.** Read the build's test
   switches before you write a test. JVM assertions being on in one build cost us 36 tests at the final review.
6. **A check names only one member of a family per round.** List the whole family yourself, from the code, and fix all
   of it in ONE save. Every save makes some checks stale, so price that before you save.
7. **Runs: exactly 4 Orion and 4 Vega, once every check passes.** You cannot buy runs while any check reads FAIL. A
   lock is one-way, and a locked version buys nothing. A bigger purchase is a decision, not a reflex.
8. **Length is the bar most tasks miss.** Orion stops when it believes it is done. It goes long only when the change
   crosses several layers of the code. An added path on one layer reads short whatever its size. Our paper measures
   of length only rank cards; they do not predict.
9. **After a batch, read the solving runs' patches** for whole families of behaviour that your reference lacks. Once,
   the best model had fixed the family we later failed on, one batch before we failed on it.
10. **A lesson must be in front of the session at the step where it bites.** File lessons by step, not by date, and
    print the step's lessons with a tool at that step. When a known rule fails again, fix the guard the same hour,
    not only the task. We hit the same hashed-test-name finding four times before we did this.

## The pipeline at a glance
| step | what you do | cost (platform tokens) | what usually kills it here |
|---|---|---|---|
| card | six questions on paper; search your own records for the repo and the idea | 0 | no answer key in the repo; an open promise; a shallow core; a repo the box refuses |
| skeleton | a complete draft with placeholder content: all four fields, a test.sh, hashed test names | prechecks 0.5 | plagiarism against older tasks (yours too, archived ones included); the repo box |
| Scope | the platform searches upstream and other submissions | 4 | an upstream duplicate, a public implementation, a maintainer's no |
| image + prompt check | one image build, then the description check | 0.5 + 4 | the AI-writing flag; a requirement count over its line |
| build | reference solution and hidden tests, in your lab | 0 | tests that pass on base; build switches; a reference fault |
| the seven checks | Verify Tests, Verify Solution, Flakiness, prompt check, Solution Quality, Reward Hacking, Test Quality | 31.5 in all | a family the judge finds that you did not list |
| batch | 4 Orion + 4 Vega | 104 | too short (Orion under 256K), too easy, nobody solves |
| Trial QA | a reviewer reads every run against the task | 30 for up to 12 runs | a false pass; tests that ask for more than the words |
| submit | one click, on the Olympus lane | 0 | an edit between the last read and the click |

One clean round on a new version costs about 170 tokens. The balance refills by 30 an hour, up to a cap of 1,500. So
the tokens are rarely the limit. Hours and Claude quota are.

## The pages
- [LESSONS-BY-STEP.md](LESSONS-BY-STEP.md): what we know, filed by the step where it bites. This is the page to keep
  open while you work.
- [PLATFORM-AS-MEASURED.md](PLATFORM-AS-MEASURED.md): the bar, the checks, prices, what each save makes stale, the
  site's habits.
- [TASK-HISTORY.md](TASK-HISTORY.md): our first accepted task, version by version: what changed, the agent runs each
  version bought (tests passed, sequence lengths, solves) and what each one taught.
- [raw-history/](raw-history/VERSIONS.md): the full record of that accepted task. TIMELINE.csv has every event (674
  rows: saves, check presses and results, run buys and ends, the submit), RUNS.csv every agent run (136 rows: model,
  status, outcome, tests passed, sequence length, compaction, minutes, refunds), and VERSIONS.md one block per version
  with the lessons (L01 to L25) beside the rows they came from. Both tables were built by script from the platform's
  own rows. Where they differ from TASK-HISTORY.md, the raw record wins.
- [HISTORY.md](HISTORY.md): what happened, what each costly mistake taught, and the guard it produced.
- [SETUP.md](SETUP.md): how the fleet is organised (lead, workers, a door session), the files and tools, the
  machines, safety, and a starter CLAUDE.md. It also corrects the 10 November kit.

## New since 23 November
- **The first acceptance.** One task passed the run bar on the road with no Orion solve (four long Orion runs, two Vega
  solves), then Trial QA, and it was accepted 19 minutes after the submit. Each acceptance also credits 500 platform
  tokens. The whole road is in [TASK-HISTORY.md](TASK-HISTORY.md).
- **Length follows the prompt's form (staff, 24 November).** A description that hands over the method keeps Orion's
  runs short. Write WHAT must hold, never HOW.
- **A novelty probe needs a test file.** Prechecks on a draft with an empty test patch charge 0.5 and skip the
  plagiarism and idea-duplicate items.
- **Hunt cards from the issue tracker, not from the code.** About 50 code-first probes gave nothing worth keeping.
  Search your own records before you keep a card: one of our two keepers was a ticket we had parked ourselves.
- **A passing idea check can still mean drop.** When most older tasks on a repo read "similar idea" to yours, other
  authors have already built that feature there.
