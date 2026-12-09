---
Title: schedule-forks
Repository: https://github.com/egraphs-good/egglog
Commit: c4f4822bfe6606240e45b22b19782d9b9a70b07f
Language: rust
Category: feature_request
Submission: https://shipd.ai/quests/olympus/challenges/kh794bgs50sfwqwk1ngb4t8vv58h9vkf
Version: v43
Accepted: 2026-11-19 21:05 UTC
---

# Problem Description

Schedule that will run each branch over the e-graph as of when you forked `(fork (saturate arith) (run expand) :keep-if (done))`. `:keep-if` can be omitted and works like `run` `:until` except at the end of each branch any that don't pass it are ignored.

Branches will be merged in order once they have all completed.

- All new terms rows and eqs will be kept, if more than 1 branch creates the same term or even same `(Vec (Vec i64))` it will just be the same term with the eqs merged.
- If a branch sets/modifies function rows those will be updated as if you used `set` the rest won't be.
- Delete/subsume will be done even if another branch modified it.

Rules that were run on an applied branch will not revisit old rows from before the fork but will see new ones made by the fork. If a branch fails or you get a `:no-merge` when trying to apply it will fail your run and not apply anything.

Should work with all sorts (including containers) and `--term-encoding` and `--proofs`. If you use `--mode desugar` it will output the fork so it can be run again the same way.
