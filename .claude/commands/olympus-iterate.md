Use the olympus-site-iteration and olympus-run-reader skills (stages/06-site-iteration.md) on: $ARGUMENTS
(a problem slug or folder under workspace/problems/).

1. Fetch the evidence, read-only: `python3 scripts/fetch-info.py --problem-dir workspace/problems/<p>` (add `--wait`
   if checks or runs are still going). If it says the login expired, stop and ask me to run
   `python3 scripts/fetch-info.py --login`. Never open .secrets/.
2. Read site/report.md and site/sync.md (say first if a local upload file differs from what the site judged).
3. Run scripts/checks_summary.py on site/checks-view.json and scripts/runs_summary.py on site/.
4. Build the finding ledger, decide the terminal outcome, make one batched repair if needed, run /olympus-check
   until LOCAL GREEN, fingerprint, list the exact upload set and what goes stale, then stop.
Do not save, push, press checks, buy runs, start Trial QA or submit.
