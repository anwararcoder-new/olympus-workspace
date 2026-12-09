# Changelog

## 2026-12-09 (full kit)

Site changes covered (Dec 2026):
- Description Quality: one purpose only, no bundled extras, no sequence-length padding, clear instructions (no "you
  can / you may / optionally"), end behaviour plus the names the tests need.
- Long horizon: design for 300K (Orion compacts at ~245-251K; every accepted Orion solve had a second window >= 103K).
- Vega is optional: 4 Orion runs with one solve above the bar is enough (Road S); Vega one at a time only when 4 Orion
  runs have 0 solves (Road W).

New in the kit:
- `scripts/fetch-info.py`: read-only site reader that replaces the shipd CLI (the CLI refuses Starter-tier accounts).
  Same backend functions and JSON shapes as CLI 0.4.3: checks, readiness, Trial QA, image status, runs and run files,
  saved content, plus `report.md`, `reports/`, `sync.md` and `local-check/uploaded.json`. Commands `/olympus-fetch`,
  `/olympus-iterate`.
- `scripts/local_check.py` + skill `olympus-local-check` + `/olympus-check`: every check that can run locally (prechecks
  mirror, Docker build, Verify Tests, Verify Solution, Flakiness, image hygiene, rebuild-safe, DQ/SQ/RH/TQ mocks),
  fix, re-run until LOCAL GREEN.
- Skill `olympus-local-review` + `/olympus-review`: local mocks of DQ, SQ, RH, TQ and Trial QA with family sweeps.
- `reference/criteria-playbook.md`, `reference/quality-checks-playbook.md`, `reference/long-horizon-300k.md`.
- `scripts/runs_summary.py`: reads `runs-list.json` as the site writes it (taskAgentCodename, output.sequenceLength,
  output.compacted), trajectories and run.txt; `--bar` default 300000; roads S/W.
- English is the kit's official language (CLAUDE.md § Language). The Arabic notes in the approved corpus were translated.

## Moving your existing work into this kit

1. Unzip this kit into a NEW folder (don't unzip over the old one).
2. Copy your old `workspace/` folder over the new kit's `workspace/` (your repos, problems, LEDGERs and site evidence).
3. If you used the old fetch-info.py, you can copy its `shipd_auth_state.json` into the new kit as
   `.secrets/shipd_auth_state.json`; otherwise run `python3 scripts/fetch-info.py --login` once.
4. `bash install.sh`, then open the folder in Claude Code.
5. For each problem that already exists on the site, link it once:
   `python3 scripts/fetch-info.py --problem-dir workspace/problems/<slug> --url <challenge URL>`.
   `site/sync.md` then tells you whether your local files are what the site has.
6. If your old kit had local edits you want to keep (scripts or skills Claude Code changed for you), ask Claude Code:
   "Diff the old kit at <path> against this one, excluding workspace/, and port any local improvement that this kit
   doesn't already have. Show me a table before changing anything."
