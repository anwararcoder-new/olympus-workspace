## G. basex-mainmem-parity rounds (Dec 2026) — Quality Checks in practice

- SQ blocking (1 round): stale `meta.size`/`lastid` after updates on main memory — the new flush mirrored only part of
  `DiskData.write`. Fix: list every field the mirrored path updates and every moment it does so; match all. Add a test
  the old reference fails, in its own identity (`propertiesAfterUpdates`), red on the pristine pin for its own reason.
- TQ blocking (5 rounds, all fair, each one member of a family): statistics/facets after OPTIMIZE ALL; builder chosen by
  a session option switched after creation (spill files); AUTOFLUSH off (sweep also caught FLUSH/db:flush, MAXCATS,
  MAXLEN); directory date after delete; directory date for the rename target, the moved directory, and implicit
  ancestors. Lesson: sweep axes (settings, lifecycle moments, routes, listings, both ends of a move, ancestors) with one
  mutant per sibling BEFORE the first TQ; the open "identical results" sentence was the root cause.
- Reverted a non-blocking SQ refactor (MemFiles) to keep `solution.patch` byte-identical: tests-only saves keep the SQ
  pass and avoid a rerun that could raise a new blocking finding.
- A short genuine Orion solve (240,632, no compaction, 3.4K below the compaction point) came from an independent simpler
  design: Stage 00 must run the "simplest independent design" collapse probe, not only a reuse shim.
- Host: VS Code's Java language server rewrites tracked `.project` files and uses ~1.4 GB (Docker Desktop OOM during
  local_gate). Close the IDE on `repo/` during export and local_gate.
- Starter tier has no CLI: `scripts/fetch-info.py` reads the same data through the browser session (checks, runs,
  run files, saved content) into `site/`; `runs_summary.py` reads agent and seq from it. A hand download into
  `site/agent-runs/<run>/` (run.txt, junit-*.xml, solution-patch.patch, trajectory.json) still works.
