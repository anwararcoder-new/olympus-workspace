# Olympus Approved 256k Seq

Approved Olympus problems, each with its saved fields, its site records and its agent runs. Everything comes from the official `shipd` CLI, and every problem folder has the same layout because one script makes it: `add-problem.py`. Never build or edit a problem folder by hand.

## Add or refresh a problem

```bash
shipd problems list --status accepted
```

```bash
python3 -I add-problem.py <problem-id> [<problem-id> ...]
```

- It runs read commands only: no tokens are spent and nothing changes on the site.
- It needs `python3` and the `shipd` CLI signed in. Sign-in is the account owner's: an agent never runs `shipd login`, never passes `--token` and never reads `~/.shipd/credentials.json`.
- The CLI reads the signed-in account's own challenges. A problem from another account is fetched by its author with this same script.
- Running it again is safe. It refreshes `problem/` and `site/`, fetches only the runs that are not here yet and rewrites the index. A run still in flight is skipped with a line; run it again when the run has ended.
- It names anything that does not belong: `not part of the layout: …`, `not a run since the cutoff, remove it: …`, `completed run without a trajectory: …`. Act on each line. A clean call prints none.

## Layout

```
<owner>__<repo>__<problem id>/
  problem/            task.json, description.md, Dockerfile, test.patch, solution.patch, and any optional text the problem has
  site/               problem-view, problem-versions, checks-view, image-status, runs-list, runs-presets: each as .json and .txt
  agent-runs/<run>/   the files the site offers for that run
  runs-index.tsv      one row per run kept, oldest first
```

- **Folder name:** the owner and repository of `githubRepoUrl` exactly as the site stores it, then the problem id.
- **`problem/`** is what `shipd problems pull` writes.
- **`site/*.json`** is each read command's `--json` output byte for byte; `site/*.txt` is the text the same command prints.
- **`agent-runs/<run>/`** holds `trajectory.json`, `solution-patch.patch`, `test-log.txt`, `junit-baseline.xml` and `junit-new.xml`, plus one of two files: `eval-result.json` for a run as first graded, `workspace-diff.patch` for a re-graded one. A run that failed on the site usually has no files and gets no folder.
- **`runs-index.tsv`** columns: `run`, `agent`, `status`, `verdict`, `sequence_length`, `compacted`, `re_eval_round`, `state`, `created_utc`, `files`.

## Which runs

- **Only runs created on or after 2026-11-17 00:00 UTC.** The site's criteria changed that day to the 256K sequence-length rule. Every earlier run was made under the earlier rules and is never downloaded.
- All runs since then are kept: stale ones, failed ones and re-grades too.
- `site/runs-list.*` is the site's whole list and still names the earlier runs. `agent-runs/` and `runs-index.tsv` hold only the kept ones.
- `state` is `current` for a run on the problem's final content, the rows the criteria count, and `stale` for a run on earlier content.
- A re-grade is its own row with its own id (`re_eval_round` 1, 2, …). It carries the date of the re-grade, the original run's trajectory, solution patch and sequence length, and its own test log and JUnit files.
- When the criteria change again, set `CUTOFF` at the top of the script, run it for every problem here and remove the run folders it names.

## What the script runs

For checking it, or when the script cannot be used. `ID` is the problem id and `DIR` its folder.

1. `shipd problems pull ID -d DIR/problem`. Pull nowhere else: the command deletes the content files in its directory that the challenge does not have.
2. For each of `problems view`, `problems versions`, `checks view`, `image status`, `runs list` and `runs presets`: `shipd <command> ID --json` into `DIR/site/<name>.json`, and `NO_COLOR=1 shipd <command> ID` into `DIR/site/<name>.txt`.
3. For each row of `DIR/site/runs-list.json` whose `createdAt` is at or after the cutoff: `shipd runs download ID --run RUN --all-artifacts -d DIR/agent-runs`. Never `--all`: it takes the earlier runs too. "Nothing downloaded" means the site has no file for that run.
4. `DIR/runs-index.tsv` from the kept rows of `runs-list.json`.

Made and tested with `shipd` 0.4.3.

## Keep it away from solvers

These folders hold reference solutions and hidden tests. Never put this folder, or a file from it, in a solver's checkout, image or prompt.
