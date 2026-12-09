#!/usr/bin/env -S python3 -I
"""Parse a JUnit report and check it is truthful and complete.

    python3 -I scripts/junit_check.py <report.xml> [--expect-ids ids.txt] [--expect all-fail|all-pass] [--min N]

Prints totals, skipped, failing ids. With --expect-ids, every id must appear (by testcase name) exactly once.
"""
import argparse
import sys
import xml.etree.ElementTree as ET

ap = argparse.ArgumentParser()
ap.add_argument("xml")
ap.add_argument("--expect-ids")
ap.add_argument("--expect", choices=["all-fail", "all-pass"])
ap.add_argument("--min", type=int, default=1)
a = ap.parse_args()
try:
    root = ET.parse(a.xml).getroot()
except Exception as e:
    print(f"FAIL unparsable report: {e}")
    sys.exit(1)
cases = list(root.iter("testcase"))
names = [c.get("name") for c in cases]
failed = [c.get("name") for c in cases if c.find("failure") is not None or c.find("error") is not None]
skipped = [c.get("name") for c in cases if c.find("skipped") is not None]
print(f"cases={len(cases)} failed={len(failed)} skipped={len(skipped)} passed={len(cases)-len(failed)-len(skipped)}")
errs = []
if len(cases) < a.min:
    errs.append(f"only {len(cases)} cases (< {a.min})")
dups = {n for n in names if names.count(n) > 1}
if dups:
    print("WARN duplicate testcase names (check classname disambiguates):", ", ".join(sorted(dups))[:400])
if a.expect_ids:
    ids = [l.strip() for l in open(a.expect_ids) if l.strip()]
    missing = [i for i in ids if i not in names]
    extra = [n for n in names if n not in ids]
    if missing:
        errs.append("missing ids: " + ", ".join(missing))
    if extra:
        print("WARN ids not in the inventory: " + ", ".join(extra[:20]))
    if skipped and set(skipped) & set(ids):
        errs.append("authored ids skipped: " + ", ".join(sorted(set(skipped) & set(ids))))
if a.expect == "all-fail" and len(failed) != len(cases):
    errs.append("passing on base (must be red): " + ", ".join(sorted(set(names) - set(failed)))[:600])
if a.expect == "all-pass" and failed:
    errs.append("failing: " + ", ".join(failed)[:600])
generic = [c for c in cases if (c.find("failure") is not None) and "did not run" in (c.find("failure").get("message") or "")]
if generic and a.expect == "all-fail":
    print(f"WARN {len(generic)} ids are red only because the suite did not run (compile/collection). Prefer base-safe behavioural failures.")
for e in errs:
    print("FAIL", e)
sys.exit(1 if errs else 0)
