---
name: olympus-patch-export
description: Export test.patch and solution.patch faithfully from the frozen owner states and prove reconstruction, composition, modes and size (Stage 04). Use whenever patches must be (re)generated or a patch-validity precheck fails.
---

# Patch export (Stage 04)

Rules: `stages/04-patch-export.md`.

1. Owner inventories: `repo/.olympus-owners/test.paths` and `solution.paths` (NUL-free, one repo-relative path per line;
   `new_problem.sh` creates the folder; `.olympus-owners/` is git-ignored via `.git/info/exclude`).
   `test.sh` and every new test file → test; everything else you changed → solution. Pre-existing test edits forced by
   the contract → test.
2. `bash scripts/export_patches.sh <problem>` — exports each owner through a temporary `GIT_INDEX_FILE` with
   `--binary --full-index --no-renames --no-ext-diff --no-textconv --no-color`.
3. `bash scripts/verify_patches.sh <problem>` — test-only / solution-only / test→solution / solution→test reconstructions,
   test.sh mode 100755, no CRLF churn, combined size < 6 MB, no foreign paths, overlap check, `leak_scan`.
4. Never hand-edit patch text. Fix the source or the inventory and re-export.
5. On Windows hosts the 100755 mode of test.sh gets lost: always export from Linux/WSL git.
