#!/usr/bin/env -S python3 -I
"""Scan patches (and the test-owned files they add) for authoring leaks and banned markers.

    python3 -I scripts/leak_scan.py <problem-dir>

Checks test.patch and solution.patch: banned words in added lines and in paths, missing hex suffix on new test
files, edits to pre-existing test files inside solution.patch, CRLF, absolute host paths, secrets, debug leftovers.
"""
import os
import re
import sys

BANNED = ["shipd", "datacurve", "olympus", "quest", "challenge", "hidden test", "hidden-test", "grader",
          "benchmark task", "reward hack", "mutant", "base-red", "anthropic", "claude", "chatgpt", "openai"]
TEST_PATH = re.compile(r"(^|/)(tests?|spec|__tests__|testing|integrationTest|test_files)(/|$)|_test\.go$|Test[A-Za-z0-9]*\.(java|kt)$|"
                       r"(^|/)test_[^/]*\.py$|_test\.py$|\.(test|spec)\.[jt]sx?$|_test\.(cc|cpp)$", re.I)
SECRET = re.compile(r"(AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|ghp_[0-9A-Za-z]{30,}|xox[bp]-)")
HOSTPATH = re.compile(r"(/Users/[^/\s]+/|/home/[a-z][^/\s]*/|C:\\\\Users\\\\)")
DEBUG = re.compile(r"(console\.log\(|System\.out\.println\(\"DEBUG|dbg!\(|fmt\.Printf\(\"DEBUG|print\(\"DEBUG|breakpoint\(\))")


def files(patch):
    cur, new, added = None, False, []
    for line in open(patch, encoding="utf-8", errors="replace"):
        if line.startswith("diff --git "):
            if cur:
                yield cur, new, added
            m = re.match(r"diff --git a/(.*) b/(.*)$", line.rstrip("\n"))
            cur, new, added = (m.group(2) if m else line), False, []
        elif line.startswith("new file mode"):
            new = True
        elif line.startswith("+") and not line.startswith("+++"):
            added.append(line[1:])
    if cur:
        yield cur, new, added


def main():
    d = sys.argv[1]
    hash_ = open(os.path.join(d, "TEST_HASH")).read().strip().lower() if os.path.exists(os.path.join(d, "TEST_HASH")) else None
    bad, warn = [], []
    for name in ("test.patch", "solution.patch"):
        p = os.path.join(d, name)
        if not os.path.exists(p):
            warn.append(f"{name} missing")
            continue
        if b"\r\n" in open(p, "rb").read():
            warn.append(f"{name}: CRLF present (fine only if the repo file really uses CRLF)")
        for path, is_new, added in files(p):
            low_path = path.lower()
            for w in BANNED:
                if w.replace(" ", "") in low_path.replace("-", "").replace("_", ""):
                    bad.append(f"{name}: banned word '{w}' in path {path}")
            body = "\n".join(added)
            low = body.lower()
            for w in BANNED:
                for m in re.finditer(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low):
                    ctx = body[max(0, m.start() - 40): m.end() + 40].replace("\n", " ")
                    (bad if w in ("shipd", "datacurve", "olympus", "hidden test", "grader") else warn).append(
                        f"{name}: '{w}' in {path}: ...{ctx}...")
                    break
            if SECRET.search(body):
                bad.append(f"{name}: secret-like token in {path}")
            if HOSTPATH.search(body):
                warn.append(f"{name}: absolute host path in {path}")
            if DEBUG.search(body):
                warn.append(f"{name}: debug output in {path}")
            if re.search(r"\b(TODO|FIXME|XXX)\b", body) and name == "solution.patch":
                warn.append(f"{name}: TODO/FIXME added in {path}")
            if name == "solution.patch" and TEST_PATH.search(path) and not is_new:
                warn.append(f"solution.patch edits pre-existing test file {path}: allowed ONLY as mechanically forced maintenance "
                            "(regenerated snapshot, compile fix after an API change) AND the file must be excluded from base, "
                            "else verifySolution fails with base_tests_in_solution_files. Contract-superseded expectations belong in test.patch")
            if name == "test.patch" and is_new and path != "test.sh" and hash_ and TEST_PATH.search(path) and hash_ not in low_path:
                warn.append(f"test.patch: new test file without the hash '{hash_}' in its path: {path}")
        if name == "test.patch":
            txt = open(p, encoding="utf-8", errors="replace").read()
            m = re.search(r"diff --git a/test.sh b/test.sh\n(?:old mode \d+\n)?(new file mode|new mode) (\d+)", txt)
            if not m:
                if "diff --git a/test.sh b/test.sh" not in txt:
                    bad.append("test.patch does not add test.sh")
                else:
                    warn.append("test.sh mode not shown in test.patch; make sure it is 100755")
            elif m.group(2) != "100755":
                bad.append(f"test.sh mode is {m.group(2)}, must be 100755")
            if re.search(r"^\+.*\b(pip install|npm install|apt-get|curl |wget |cargo install|go install)\b", txt, re.M):
                bad.append("test.patch adds an install/download command (prechecks: no package installations in test.sh)")
    for w in warn:
        print("WARN", w)
    for b in bad:
        print("FAIL", b)
    if bad:
        sys.exit(1)
    print("OK")


main()
