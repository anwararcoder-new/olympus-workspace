#!/usr/bin/env bash
# Prove test.patch / solution.patch reconstruct the intended trees on the pristine pin, compose in both orders,
# keep test.sh executable, stay under 6 MB together, and pass the leak scan.
#   bash scripts/verify_patches.sh <problem-dir>
set -uo pipefail
export LC_ALL=C
P="$(cd "$1" && pwd)"; R="$P/repo"; KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PIN="$(tr -d '[:space:]' < "$P/Base Commit.txt")"
fail=0; ok() { echo "PASS $*"; }; bad() { echo "FAIL $*"; fail=1; }
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cd "$R"
size=$(( $(stat -c %s "$P/test.patch") + $(stat -c %s "$P/solution.patch") ))
[ "$size" -lt 6000000 ] && ok "combined size $size bytes < 6 MB" || bad "combined size $size bytes >= 6 MB"

apply_tree() { # <name> <patch...>
  local idx="$TMP/idx.$1"; shift
  GIT_INDEX_FILE="$idx" git read-tree "$PIN" || return 1
  for p in "$@"; do
    GIT_INDEX_FILE="$idx" git apply --cached --check "$p" 2>"$TMP/err" || { cat "$TMP/err"; return 1; }
    GIT_INDEX_FILE="$idx" git apply --cached "$p" || return 1
  done
  GIT_INDEX_FILE="$idx" git write-tree
}
check() { # <label> <expected-file> <patches...>
  local label="$1" exp="$2"; shift 2
  local got; got="$(apply_tree "$label" "$@")" || { bad "$label: does not apply"; return; }
  if [ -f "$exp" ]; then
    [ "$got" = "$(cat "$exp")" ] && ok "$label tree $got" || bad "$label tree $got != intended $(cat "$exp")"
  else ok "$label applies (tree $got; no intended tree recorded)"; fi
  echo "$got" > "$TMP/got.$label"
}
check test-only "$P/.tree.test" "$P/test.patch"
check solution-only "$P/.tree.solution" "$P/solution.patch"
check test-then-solution "$P/.tree.combined" "$P/test.patch" "$P/solution.patch"
check solution-then-test "$P/.tree.combined" "$P/solution.patch" "$P/test.patch"

mode="$(GIT_INDEX_FILE="$TMP/idx.test-only" git ls-files -s -- test.sh | awk '{print $1}')"
[ "$mode" = 100755 ] && ok "test.sh mode 100755" || bad "test.sh mode '$mode' (must be 100755 at repo root)"

tp="$(git apply --numstat "$P/test.patch" | awk '{print $3}' | sort)"; sp="$(git apply --numstat "$P/solution.patch" | awk '{print $3}' | sort)"
inter="$(comm -12 <(echo "$tp") <(echo "$sp"))"
[ -z "$inter" ] && ok "path sets disjoint" || bad "path sets overlap: $inter"
GIT_INDEX_FILE="$TMP/idx.test-then-solution" git ls-files -u | grep -q . && bad "unmerged entries" || ok "no unmerged entries"
for pp in test.patch solution.patch; do
  GIT_INDEX_FILE="$TMP/idx.ws" git read-tree "$PIN"
  GIT_INDEX_FILE="$TMP/idx.ws" git apply --cached --check --whitespace=error-all "$P/$pp" >/dev/null 2>&1 || echo "WARN whitespace issues added by $pp (trailing spaces / space before tab)"
done
grep -q $'\r' "$P/test.patch" "$P/solution.patch" && echo "WARN CR bytes inside a patch (ok only if the repo files use CRLF)"
python3 -I "$KIT/scripts/leak_scan.py" "$P" || fail=1
[ $fail -eq 0 ] && echo "ALL PASS" || { echo "SOME CHECKS FAILED"; exit 1; }
