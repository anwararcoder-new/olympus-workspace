Fetch the current site state of: $ARGUMENTS (a problem slug or folder under workspace/problems/, optionally followed
by the challenge URL the first time).

Run `python3 scripts/fetch-info.py --problem-dir workspace/problems/<p> [--url <challenge URL>]` (read-only). If it says
the login expired, stop and ask me to run `python3 scripts/fetch-info.py --login`. Never open .secrets/.
Then show me, short: the readiness rows that are not pass, every quality check result with its blocking items, the
Scope Gate verdict, Trial QA state, the runs (python3 -I scripts/runs_summary.py workspace/problems/<p>/site), and
anything in site/sync.md that is not identical. Change nothing else.
