Use the olympus-local-check skill (skills/olympus-local-check/SKILL.md) on: $ARGUMENTS
(a problem slug or path under workspace/problems/; add --full to make the first round a full round).

Loop until LOCAL GREEN or a stop rule fires:
1. `python3 -I scripts/local_check.py run workspace/problems/<p>` and read `site/local-check/report.md`.
2. `python3 -I scripts/local_check.py mocks workspace/problems/<p>`. Run only the MISSING/STALE/FAIL mocks with the
   olympus-local-review skill (fresh subagent each, cheapest first), then `local_check.py record` each verdict.
3. Write the round in LEDGER § Local check rounds.
4. Triage every failure, reproduce it, and fix its root cause in the owning file, all in one batch. Never weaken a test, never
   hand-edit a patch, description last. Re-export with `bash scripts/export_patches.sh`, then run the loop again.
5. When nothing fails, run a final `--full` round (add `--pull` if online).

Stop and ask me when the same failure survives two rounds, a fix needs a description meaning change or an 11th
requirement, a sentence is too broad, docker is unusable, round 6 is reached, or a fix would touch something a site
check already passed only for a non-blocking note.

At the end, show the gate table, mock table, upload fingerprint, the exact upload set, and what a new upload would
make stale. Do not upload, push, press checks or buy runs.
