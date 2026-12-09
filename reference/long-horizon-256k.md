# Long horizon: designing for the 256K "Long Orion runs" row

This is the most important constraint of the current bar. It is decided at **Stage 00** (idea choice) and protected at
**Stage 01** (how the description is written). Nothing later can add length honestly.

## 1. What actually produces a 256K Orion run

Sequence length only crosses 256K when Orion **fills its context window once and keeps working** (one compaction).
A run that finishes inside one window reports ≤ ~247K no matter how good it is. So the question for every idea is:

> Will a competent Orion run have to read and hold so much of the repository that it compacts at least once before it believes it is done?

Evidence from the approved corpus and the hibernate history:

| Lever | Effect on Orion length | Evidence |
|---|---|---|
| Change crosses ≥ 2 layers that must be **reworked** (not just one new path) | long | "A change that adds one path on one layer read ≈ 136K whatever its size. Only a fix that also reworked a second layer carried every Orion run past 256K." |
| Language/ecosystem | Java ≥ Rust ≈ C++ ≈ Go ≫ Python/JS | corpus is 6 JVM, 5 Rust, 4 Go, 1 C++; staff rule of thumb |
| Description states WHAT, not HOW | long | staff (24 Nov): a text that hands over the method keeps runs short |
| Hints / naming the hard part | **short** | 3 "X included" qualifiers cut Orion avg ≈ 372K → 300K; one sentence moved Orion 0/4 → 3/4 short solves |
| Named extra consumer (REST, MCP, CLI, serializer, second backend) | longer | REST clause raised compacted runs 8/13 → 10/12 |
| Several independent difficulty families (5–8) | keeps solve rate low without one wall | one family alone gave Orion 10 solves in 20 runs |
| A single wall every run hits | all-or-nothing, bad | 24 of 25 Orion runs failed one index-growth family |
| Bigger test suite, slower build, bigger reference | **no effect** on length | hibernate L11 |

## 2. Shapes that worked (approved, post-17 Nov)

- **New operation equal to a sequence of existing ones without their side effects** (sirix `dropRevisionsBefore`, `changeVersioning`, `forkResource`; geode `moveToDiskStore`). The repo itself is the oracle.
- **A second door that must answer exactly what the first door answers** (ferret debugger `Invoke`, `ReplaceFunction`, `MockFunction` vs the running VM; ladybug fwd/bwd tables vs `both`; PRQL source map vs `compile`).
- **A writer whose output the repo's own reader returns unchanged** (rhai artifact modules vs the walker; teavm cached wasm vs from-scratch build).
- **An optimization with unchanged visible behaviour across every query shape** (ferret SORT+LIMIT bounded heap, category `refactor`).
- **A language/standard feature through parser → typechecker → evaluator → codegen → formatter/IDE** (fe range patterns; egglog fork schedule with `--proofs`, `--term-encoding`, `desugar`).
- **A protocol feature end to end** (str0m FlexFEC: SDP negotiation + send + receive + RTCP).

Typical reference size: **+770 to +5,364 added lines, 8–115 files**, solutions touching 3–6 subsystems. There is no LOC floor;
LOC is a symptom, not the goal.

## 3. Stage-00 length forecast (mandatory before AVAILABLE)

For each serious idea, write in the Stage 00 Record:

1. **Layers that must be reworked** (not merely touched). Need ≥ 2, prefer ≥ 3. Name the files and their sizes at the pin.
2. **Reading load**: the files a competent solver must read to be confident (entry points, the semantic authority,
   each consumer, persistence/recovery, tests of each area). Rough token estimate (≈ 10 tokens per line of code).
   Want ≥ 160K tokens of genuinely necessary reading so that 69K + 1.16 × read ≥ 256K with margin.
3. **Modes the promise must hold across** (backends, versioning types, storage modes, targets, sync/async, reopen).
   Each mode is a reason to read another path.
4. **Shortcut test**: could a solver reach green by editing one file / one function after grep-ing the nouns in the
   description? If yes → too short. Reject or widen to the natural complete outcome (never pad).
5. **Language weight** from the table above.
6. **Verdict**: LONG (confident), EDGE (needs the quick-check gate), SHORT (reject).

## 4. Stage-01 length protection (description rules)

- Write the observable outcome, the public names tests call, the modes it must hold across, and the limits.
- Never name internal classes, files, helpers, or "the hard part". Never explain how.
- Do not add "X included" qualifiers for things a careful solver would find anyway. Each one shortens Orion.
- Naming *consumers / modes* (REST, MCP, JSON and XML, every versioning type, every target) is good: it is WHAT, and it forces reading.
- Keep ≤ 10 requirements; spread difficulty across 5–8 families so no single sentence is a wall.

## 5. Platform gates for length

1. Prechecks → **Predicted Orion run length**. A warning ("predicted median < 200K") is advisory but serious: rethink scope before building tests.
2. Quick check: **buy ONE Orion run first**. If it finishes un-compacted and green → task is too easy/short; if it finishes un-compacted and red on a fair family → length risk for Road W; read it.
3. Full batch only when the single Orion run compacted (≥ ~296K) or failed fairly.
4. If Orion solves short (< 256K): do **not** proceed to Trial QA. Find the surviving central promise the short run skipped (per-agent code comparison against the reference, file by file) and add a fair test, or find the missing natural scope. Never pad.

## 6. What never works

- Traps (one obscure detail a solver sees or doesn't). They don't lengthen runs; they produce unfair fails.
- Padding the solution or adding separable features to look big.
- Long descriptions. Length of text ≠ length of runs. Approved texts are 200–334 words.
- Running more batches on unchanged bytes hoping for a long solve.
