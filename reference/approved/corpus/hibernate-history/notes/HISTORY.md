# History: what happened, what it cost, what it taught

These are the parts of our history that would change how fast someone else delivers. Every lesson below already sits
at its step in LESSONS-BY-STEP.md. This page explains why it is there.

## Timeline
- **Late September 2026.** The fleet starts: one lead session and several worker sessions in tmux, each worker owning
  its ideas end to end. That was the old platform, with its older checks, an auto-review and Nova runs.
- **Mid October.** The owner's standing rules took shape:
  - we write the descriptions ourselves, in natural words, with no tricks to fool the checks;
  - a ready task is submitted without asking;
  - adjust a task before dropping it;
  - never answer "no delivery" with a report, fix the specific cause.

  On 16 October the fleet restarted with lanes, each owned by one worker.
- **Late October.** More than 200 drafts ended archived under the old bar. Looking back, many were good ideas built the
  wrong way, parked again and again instead of adjusted. We also learned that task content is confidential under the
  platform's terms. A packet of tasks made "for a friend" was withdrawn.
- **10 November.** The automation kit was published (the tooling of this fleet).
- **17 November.** The platform relaunched, with seven quality checks, Trial QA and a new run bar. We measured how each
  new check behaves within the first day.
- **21 November, 08:17 UTC.** The bar changed: no Nova runs needed, one pass by Orion or Vega, Orion at most 1 in 4,
  and 256K of sequence length. Several of our tasks that met the old bar now read too short.
- **21 November, afternoon.** One signal sent to a parent process stopped all 13 sessions, the browser, the hub and
  every timer. From then on, a hook refuses that command shape.
- **22 November.** We spent 1,448 tokens in a day and delivered nothing. The owner set two rules:
  - platform first: no heavy local runs where a few platform tokens answer the question;
  - never park a task on our own measure when it is stricter than the task's words.
- **23 November.** A first-principles review of everything:
  - the six questions on paper before any draft;
  - lessons filed by step and printed by tools at that step;
  - a guard for each lesson that had failed twice;
  - recurring duties (appeals) turned into timers.
- **24 November, 07:04 UTC.** Our first task on the relaunched platform was accepted, after 17 versions, 136 agent
  runs and three Trial QA rounds. Its road, version by version, is in [TASK-HISTORY.md](TASK-HISTORY.md).

## Where we stood on 23 November
- About 170 runs on 6 tasks since the relaunch, and none accepted yet.
- Four tasks died because Orion read too short, and one because it was too easy.
- The nearest task, a large Java ORM change, is the only one whose rows have the accepted shape:
  - its Orion runs all read long;
  - it has had one legitimate Vega solve;
  - it missed the bar once by one Orion run that stopped at 242K, and once at Trial QA (below).

  A new version is in its checks, with a batch to follow automatically when all seven pass. (That was v17. It met
  the bar with four long Orion runs and two Vega solves, passed Trial QA, and was accepted on 24 November.)
- A second task, a Java decompiler change, has passed its prechecks and Scope and is rewriting its description after
  the AI-writing flag.

## The costly mistakes, and the guard each one produced
| what happened | what it cost | the lesson | the guard now |
|---|---|---|---|
| Lessons were filed by the date we learned them. A session had to remember a lesson before it could find it. The same hashed-test-name finding came back four times | a failed precheck each time, and the owner's trust in our notes | a lesson must be in front of the session at its step | step cards printed by tools at the step; "known rule failed" means fix the guard the same hour |
| We looked for the ways tasks die after the build, not before the draft | three of the four ways our tasks died were visible on paper | answer the six questions on paper first | the card gate G1 to G6 |
| The description was written last and repaired after the checks | three of three late text repairs failed the prompt check on one task | text first, pressed on the skeleton, then left alone | skeleton order: prechecks, Scope, image, prompt check |
| Expected answers came from outside the repo (another engine, the docs) | Test Quality failed five of five on one task, which then parked | the repo must hold the answer key | G1 and G2 |
| JVM assertions were switched on in the build's test task | 36 tests at Trial QA failed candidates only because of the switch | read the build's test switches before writing tests | build card item 2 |
| A solve that was wrong passed every test | Trial QA ruled it a false pass | write the likely wrong solutions first; read every passing tree before any press | G4, and end-game item 3 |
| The best model's patches held the family we lacked, and nobody read them | a Solution Quality failure one batch later, and a full fix round | read the solving patches after every batch | batch and fail cards |
| An open clause ("our reads also follow ...") was never set against base's commonest read | a Solution Quality failure | an open clause meets every path of base | text card item 4 |
| Tests were added to a shared base class while a count table in test.sh stayed old | Verify Solution failed on 9 synthetic rows | the count table must equal the real counts | a count checker before every save with tests |
| Tasks were parked on our own measure, which was stricter than the task's words | good tasks dropped; the owner overruled | read the red against the words first | fail card item 2 |
| A lesson from ONE case was written down as a rule for EVERY case | rules that blocked good moves | facts are facts; everything else is a default with its case | PRINCIPLES: write one ledger line when you deviate |
| Heavy local runs answered what a few platform tokens would have answered | hours and Claude quota (scarce), to save tokens (plentiful) | platform first, after a clean static read | the owner's rule of 22 November |
| A signal was sent to a looked-up parent process | the whole fleet stopped | stop only what you started, by its own id, in a separate command | a hook that refuses the shape |
| `prlimit --as=4G` was used to cap a test run | it means 4 bytes, so the test segfaulted | give the size in bytes: `--as=4294967296` | the rule in CLAUDE.md |
| A duty was left to a worker's memory (appealing early-terminated runs) | rows went unappealed | a recurring duty is a machine with a proof of life | the appeals timer and its heartbeat file |
| Bytes were edited after they had been handed to a second reader | the bytes saved were not the bytes that were read | freeze the exact bytes in a read-only file named by its checksum | the hand-over rule |
| The upload path changed, and its guard did not come along | a lint that blocked plain test names ran on nothing for five days | a changed road takes its guards along | new-step card item 3 |
| The lead session did the building itself | it burned the scarcest model's quota | the lead decides and reviews; workers build | the role split in SETUP.md |

## What we would do differently from day one
1. Spend the first hour on the bar and the six questions, not on building.
2. Press prechecks, Scope and the prompt check on a skeleton the same day the idea is picked. They cost 9 tokens
   together and kill most ideas.
3. Keep one facts register with a source and a re-check date per line, and take every number from it, never from
   memory.
4. Write a prediction before every paid step and score it after. The scores showed us which of our measures were
   noise.
5. Make every recurring duty a timer from the start, and give it a heartbeat you can read.
6. Let one session own the browser and every paid click, and space the page loads.
7. Adjust before you drop. Most of our archived drafts were not bad ideas. They were built before we knew what the
   checks read.
