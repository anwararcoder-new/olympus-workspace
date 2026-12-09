#!/usr/bin/env bash
# Export test.patch and solution.patch from the working tree of <problem>/repo against Base Commit.txt.
#   bash scripts/export_patches.sh <problem-dir>
# Ownership comes from repo/.olympus-owners/{test,solution}.paths (one repo-relative path per line, deletions included).
# Every changed path must be owned by exactly one owner; unexplained changes abort the export.
set -euo pipefail
export LC_ALL=C   # sort/comm must agree on byte order (uutils sort follows the locale)
P="$(cd "$1" && pwd)"; R="$P/repo"
PIN="$(tr -d '[:space:]' < "$P/Base Commit.txt")"
OWN="$R/.olympus-owners"
[ -f "$OWN/test.paths" ] && [ -f "$OWN/solution.paths" ] || { echo "missing $OWN/{test,solution}.paths" >&2; exit 1; }
cd "$R"
[ "$(git rev-parse "$PIN^{commit}")" = "$PIN" ] || { echo "pin not found" >&2; exit 1; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
# every changed path vs the pin: tracked modifications/deletions + untracked files (respecting .gitignore and info/exclude)
{ git diff --name-only -z "$PIN" --; git ls-files -z --others --exclude-standard; } | tr '\0' '\n' | sed '/^$/d' | sort -u > "$TMP/changed"
grep -v '^\s*$' "$OWN/test.paths" | sort -u > "$TMP/test" || true
grep -v '^\s*$' "$OWN/solution.paths" | sort -u > "$TMP/sol" || true
overlap="$(comm -12 "$TMP/test" "$TMP/sol")"
[ -z "$overlap" ] || { echo "paths owned by both (needs the audited shared-path procedure, Stage 04 §1):" >&2; echo "$overlap" >&2; exit 1; }
unowned="$(comm -23 "$TMP/changed" <(sort -u "$TMP/test" "$TMP/sol"))"
[ -z "$unowned" ] || { echo "changed but unowned (assign to an owner, revert, or if it is build residue delete it / add it to .git/info/exclude):" >&2; echo "$unowned" >&2; exit 1; }
for f in test sol; do
  stale="$(comm -13 "$TMP/changed" "$TMP/$f")"
  [ -z "$stale" ] || echo "note: listed in $f but unchanged vs pin: $(echo "$stale" | tr '\n' ' ')" >&2
done
grep -qx 'test.sh' "$TMP/test" || { echo "test.sh must be test-owned" >&2; exit 1; }
[ -x test.sh ] || { echo "test.sh is not executable (chmod +x test.sh)" >&2; exit 1; }
if [ "$(git config --get core.filemode || echo true)" = false ]; then
  echo "core.filemode=false (e.g. fuseblk/NTFS mount): file modes would be lost. Export from a clone on a Linux filesystem (tmpfs/ext4)." >&2; exit 1
fi

export_owner() { # <list> <out>
  local idx="$TMP/index.$2"
  GIT_INDEX_FILE="$idx" git read-tree "$PIN"
  while IFS= read -r path; do
    if [ -e "$path" ] || [ -L "$path" ]; then
      GIT_INDEX_FILE="$idx" git update-index --add -- "$path"
    else
      GIT_INDEX_FILE="$idx" git update-index --force-remove -- "$path"
    fi
  done < "$1"
  GIT_INDEX_FILE="$idx" git diff --cached --binary --full-index --no-ext-diff --no-textconv --no-color \
    --ignore-submodules=none --submodule=short --no-renames "$PIN" > "$P/$2"
  GIT_INDEX_FILE="$idx" git write-tree > "$TMP/tree.$2"
  [ -s "$P/$2" ] || { echo "$2 is empty" >&2; exit 1; }
}
export_owner "$TMP/test" test.patch
export_owner "$TMP/sol" solution.patch
printf '%s\n' "$(cat "$TMP/tree.test.patch")" > "$P/.tree.test"
printf '%s\n' "$(cat "$TMP/tree.solution.patch")" > "$P/.tree.solution"
# intended combined tree
GIT_INDEX_FILE="$TMP/index.all" git read-tree "$PIN"
cat "$TMP/test" "$TMP/sol" | while IFS= read -r path; do
  if [ -e "$path" ] || [ -L "$path" ]; then GIT_INDEX_FILE="$TMP/index.all" git update-index --add -- "$path"
  else GIT_INDEX_FILE="$TMP/index.all" git update-index --force-remove -- "$path"; fi
done
GIT_INDEX_FILE="$TMP/index.all" git write-tree > "$P/.tree.combined"
ls -l "$P/test.patch" "$P/solution.patch"
echo "intended trees: test=$(cat "$P/.tree.test") solution=$(cat "$P/.tree.solution") combined=$(cat "$P/.tree.combined")"
