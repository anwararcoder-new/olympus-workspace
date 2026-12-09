#!/usr/bin/env -S python3 -I
"""Fingerprint the upload set of a problem (what you paste/upload to the site).

    python3 -I scripts/fingerprint.py <problem-dir> [--append-ledger]
"""
import hashlib
import os
import sys

FIELDS = ["Title.txt", "Category.txt", "meta.md", "test.patch", "solution.patch", "Dockerfile", "Base Commit.txt", "Repo.txt"]
d = sys.argv[1]
h = hashlib.sha256()
rows = []
for f in FIELDS:
    p = os.path.join(d, f)
    if not os.path.exists(p):
        rows.append(f"{f:16} MISSING")
        h.update(f"{f}:missing\n".encode())
        continue
    b = open(p, "rb").read()
    dg = hashlib.sha256(b).hexdigest()
    rows.append(f"{f:16} {len(b):>9} bytes  sha256 {dg[:16]}")
    h.update(f"{f}:{len(b)}:{dg}\n".encode())
for t in (".tree.test", ".tree.solution", ".tree.combined"):
    p = os.path.join(d, t)
    if os.path.exists(p):
        v = open(p).read().strip()
        rows.append(f"{t:16} {v}")
        h.update(f"{t}:{v}\n".encode())
fp = h.hexdigest()
print("\n".join(rows))
print(f"UPLOAD FINGERPRINT {fp[:16]}")
if "--append-ledger" in sys.argv:
    with open(os.path.join(d, "LEDGER.md"), "a", encoding="utf-8") as fh:
        fh.write(f"\n- upload fingerprint {fp[:16]}: " + "; ".join(r.split()[0] + " " + (r.split()[-1]) for r in rows) + "\n")
