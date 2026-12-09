#!/usr/bin/env bash
# Stage-05 proof: build the image from a clean pinned checkout (Dockerfile outside the context), then run the 4 cells
# in fresh containers with --network none as uid 1000:
#   test-only base (rc 0) | test-only new (rc != 0, all authored red) | combined base (rc 0) | combined new (rc 0)
#   bash scripts/local_gate.sh <problem-dir> [--keep-image]
set -uo pipefail
P="$(cd "$1" && pwd)"; KIT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
command -v docker >/dev/null || { echo "UNPROVEN: docker not available here. Run this script on a machine with docker."; exit 3; }
PIN="$(tr -d '[:space:]' < "$P/Base Commit.txt")"
# Docker Desktop only shares $HOME by default, so keep the bind-mounted scratch dir there.
mkdir -p "$HOME/.cache/olympus-local-gate"
TMP="$(mktemp -d "$HOME/.cache/olympus-local-gate/run.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
TAG="olympus-local-$(basename "$P" | tr 'A-Z' 'a-z' | tr -c 'a-z0-9\n' '-')"
git clone --quiet --no-hardlinks "$P/repo" "$TMP/ctx" && git -C "$TMP/ctx" checkout --quiet --detach "$PIN"
rm -rf "$TMP/ctx/.olympus-owners"
echo "== build $TAG"
docker build -f "$P/Dockerfile" -t "$TAG" "$TMP/ctx" > "$TMP/build.log" 2>&1 || { tail -50 "$TMP/build.log"; echo "FAIL build"; exit 1; }
grep -nE "(PASS|FAIL|ok  |--- (PASS|FAIL)|Tests run:|test result:)" "$TMP/build.log" | head -5 | sed 's/^/WARN build log looks like tests ran: /'
cp "$P/test.patch" "$P/solution.patch" "$TMP/"
cell() { # <label> <patches> <mode> <expect rc: zero|nonzero>
  local label="$1" patches="$2" mode="$3" exp="$4"
  mkdir -p "$TMP/out-$label" && chmod 777 "$TMP/out-$label"
  docker run --rm --network none --user 1000:1000 -v "$TMP:/patches:ro" -v "$TMP/out-$label:/out" -w /app "$TAG" bash -c "
    for p in $patches; do git -c safe.directory='*' apply /patches/\$p || exit 97; done
    ./test.sh --output_path /out/report.xml $mode" > "$TMP/$label.log" 2>&1
  local rc=$?
  [ $rc -eq 97 ] && { echo "FAIL $label: patch did not apply inside the image"; FAILED=1; return; }
  cp "$TMP/out-$label/report.xml" "$TMP/$label.xml" 2>/dev/null || echo '<testsuites/>' > "$TMP/$label.xml"
  local summary; summary="$(python3 -I "$KIT/scripts/junit_check.py" "$TMP/$label.xml" 2>&1 | head -1)"
  local cases; cases="$(python3 -I -c 'import sys,xml.etree.ElementTree as E; print(sum(1 for _ in E.parse(sys.argv[1]).getroot().iter("testcase")))' "$TMP/$label.xml" 2>/dev/null || echo 0)"
  if [ $rc -ge 125 ] || [ "$cases" -eq 0 ]; then
    echo "FAIL $label rc=$rc cases=$cases (docker/harness error, not a test result)"; tail -20 "$TMP/$label.log"; FAILED=1; return
  fi
  if { [ "$exp" = zero ] && [ $rc -eq 0 ]; } || { [ "$exp" = nonzero ] && [ $rc -ne 0 ]; }; then
    echo "PASS $label rc=$rc $summary"
  else
    echo "FAIL $label rc=$rc (expected $exp) $summary"; tail -20 "$TMP/$label.log"; FAILED=1
  fi
  cp "$TMP/$label.xml" "$P/site/local-$label.xml" 2>/dev/null
}
FAILED=0
cell test-base "test.patch" base zero
cell test-new "test.patch" new nonzero
python3 -I "$KIT/scripts/junit_check.py" "$TMP/test-new.xml" --expect all-fail | tail -3
cell combined-base "test.patch solution.patch" base zero
cell combined-new "test.patch solution.patch" new zero
[ "${2:-}" = "--keep-image" ] || docker rmi -f "$TAG" >/dev/null 2>&1
[ $FAILED -eq 0 ] && echo "ALL 4 CELLS PASS" || exit 1
