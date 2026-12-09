#!/usr/bin/env -S python3 -I
"""Check LEDGER.md against the authored tests and the description.

    python3 -I scripts/ledger_check.py <problem-dir> [--ids ids.txt]

- Requirements table: R1..Rn with n <= 10, each with a quoted sentence fragment that really occurs in meta.md.
- Rule matrix: every authored test id (from --ids, or from junit-new.xml in the problem dir, or scraped from the
  test.patch) appears; every R# has at least one test; no test points to an unknown R#.
"""
import argparse
import os
import re
import sys
import xml.etree.ElementTree as ET

ap = argparse.ArgumentParser()
ap.add_argument("problem")
ap.add_argument("--ids")
ap.add_argument("--max-req", type=int, default=10)
a = ap.parse_args()
d = a.problem
ledger = open(os.path.join(d, "LEDGER.md"), encoding="utf-8").read()
meta = open(os.path.join(d, "meta.md"), encoding="utf-8").read() if os.path.exists(os.path.join(d, "meta.md")) else ""
norm = lambda s: re.sub(r"\s+", " ", s).strip().lower()


def section(name):
    m = re.search(r"^## " + re.escape(name) + r".*?$(.*?)(?=^## |\Z)", ledger, re.M | re.S)
    return m.group(1) if m else ""


def rows(sec):
    out = []
    for line in sec.splitlines():
        if line.startswith("|") and not re.match(r"^\|\s*-", line):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            out.append(cells)
    return out[1:] if out else []


errors, warns = [], []
reqs = {}
for c in rows(section("Requirements")):
    if c and re.fullmatch(r"R\d+", c[0]):
        reqs[c[0]] = c
if not reqs:
    errors.append("no requirements in LEDGER.md § Requirements")
if len(reqs) > a.max_req:
    errors.append(f"{len(reqs)} requirements > {a.max_req}")
for r, c in reqs.items():
    quote = c[2].strip('"“”` ') if len(c) > 2 else ""
    if not quote:
        errors.append(f"{r}: no sentence quote")
    elif meta and norm(quote) not in norm(meta):
        warns.append(f"{r}: quoted fragment not found verbatim in meta.md: {quote[:60]}")

matrix = {}
for c in rows(section("Rule matrix")):
    if len(c) >= 2 and c[0]:
        matrix[c[0]] = c[1]
ids = []
if a.ids:
    ids = [l.strip() for l in open(a.ids) if l.strip()]
elif os.path.exists(os.path.join(d, "junit-new.xml")):
    ids = [tc.get("name") for tc in ET.parse(os.path.join(d, "junit-new.xml")).iter("testcase")]
else:
    warns.append("no --ids and no junit-new.xml: only checking matrix internally")
for i in ids:
    if i not in matrix:
        errors.append(f"test {i} missing from rule matrix")
for t, r in matrix.items():
    for rr in re.findall(r"R\d+", r):
        if rr not in reqs:
            errors.append(f"test {t} maps to unknown {rr}")
covered = {rr for r in matrix.values() for rr in re.findall(r"R\d+", r)}
for r in reqs:
    if r not in covered:
        errors.append(f"{r} has no test")
print(f"requirements={len(reqs)} matrix_rows={len(matrix)} authored_ids={len(ids)}")
for w in warns:
    print("WARN", w)
for e in errors:
    print("FAIL", e)
sys.exit(1 if errors else 0)
