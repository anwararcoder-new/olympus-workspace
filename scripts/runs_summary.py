#!/usr/bin/env -S python3 -I
"""Summarize Olympus agent runs and check the roads for the current bar (Dec 2026 rules).

    python3 -I scripts/runs_summary.py <dir> [--bar 300000] [--all]

<dir> may contain runs-list.json (scripts/fetch-info.py or the CLI), runs-index.tsv, and/or agent-runs/<run>/ folders
(fetch-info.py, CLI download or manual download) with run.txt, trajectory.json, eval-result.json, junit-new.xml,
junit-baseline.xml.
Agent: run.txt "Solver:" > index files > folder name (Vega checked before Orion).
Sequence length / compaction: trajectory.json final_metrics.extra (sequence_length, sequence_windows, compacted) > index.
Solved: verdict PASS* > eval-result > (junit-new all pass and junit-baseline all pass).
Rules: Orion >= 4 runs; Orion solves <= 25 %; >= 1 solve (Orion or Vega); every Orion solve >= bar, or with no Orion
solve the shortest Orion run >= bar. Vega runs are optional (buy only when 0 Orion solves).
"""
import collections
import csv
import glob
import json
import os
import re
import sys
import xml.etree.ElementTree as ET

args = sys.argv[1:]
if not args:
    print(__doc__)
    sys.exit(2)
root = args[0]
show_all = "--all" in args
BAR = int(args[args.index("--bar") + 1]) if "--bar" in args else 300_000
runs = {}


def num(v):
    try:
        return int(str(v).replace(",", ""))
    except (TypeError, ValueError):
        return None


def entry(rid):
    return runs.setdefault(rid, dict(id=rid))


for p in glob.glob(os.path.join(root, "**", "runs-index.tsv"), recursive=True):
    for r in csv.DictReader(open(p, encoding="utf-8"), delimiter="\t"):
        e = entry(r["run"])
        e.update(agent=r.get("agent"), verdict=r.get("verdict"), seq=num(r.get("sequence_length")),
                 compacted=str(r.get("compacted")).lower() in ("true", "1", "yes"), state=r.get("state"))
for p in glob.glob(os.path.join(root, "**", "runs-list.json"), recursive=True):
    data = json.load(open(p, encoding="utf-8"))
    rows = data if isinstance(data, list) else data.get("runs") or data.get("items") or []
    for r in rows:
        rid = r.get("id") or r.get("_id") or r.get("runId")
        if not rid:
            continue
        if r.get("scratched") or (r.get("status") and r.get("status") not in ("completed",)):
            continue  # scratched, failed on the site, or still running: not a graded rollout
        out = r.get("output") if isinstance(r.get("output"), dict) else {}
        e = entry(rid)
        e.setdefault("agent", r.get("taskAgentCodename") or r.get("agentCodename") or r.get("agent") or r.get("codename"))
        e.setdefault("verdict", r.get("verdict") or out.get("verdict") or (r.get("evaluation") or {}).get("verdict"))
        e.setdefault("seq", num(out.get("sequenceLength") or r.get("sequenceLength") or r.get("sequence_length")))
        e.setdefault("compacted", bool(out.get("compacted") if "compacted" in out else r.get("compacted")))
        e.setdefault("state", "stale" if r.get("stale") else "current")
        e.setdefault("label", r.get("label"))
        if out.get("summary"):
            e.setdefault("summary", out.get("summary"))

folders = {os.path.dirname(p) for pat in ("run.txt", "trajectory.json", "eval-result.json", "junit-new.xml")
           for p in glob.glob(os.path.join(root, "**", pat), recursive=True)}
for d in sorted(folders):
    name = os.path.basename(d)
    rid, label, agent = name, None, None
    rt = os.path.join(d, "run.txt")
    if os.path.exists(rt):
        txt = open(rt, encoding="utf-8", errors="replace").read()
        m = re.search(r"Run ID:\s*(\S+)", txt)
        rid = m.group(1) if m else name
        m = re.search(r"Solver:\s*(\w+)", txt)
        agent = m.group(1) if m else None
        m = re.search(r"Run:\s*(.+)", txt)
        label = m.group(1).strip() if m else None
    e = entry(rid)
    e["folder"] = name
    e["label"] = label or e.get("label")
    low = name.lower()
    if agent:
        e["agent"] = agent
    elif not e.get("agent"):
        e["agent"] = "Vega" if low.startswith("vega") else ("Orion" if low.startswith("orion") else
                     ("Vega" if "vega" in low else ("Orion" if "orion" in low else "?")))
    tj = os.path.join(d, "trajectory.json")
    if os.path.exists(tj):
        try:
            ex = json.load(open(tj, encoding="utf-8"))["final_metrics"]["extra"]
            if ex.get("sequence_length") is not None:
                e["seq"] = int(ex["sequence_length"])
            if ex.get("sequence_windows") is not None:
                e["windows"] = ex["sequence_windows"]
            if "compacted" in ex:
                e["compacted"] = bool(ex["compacted"])
            elif e.get("windows") is not None:
                e["compacted"] = len(e["windows"]) > 1
        except Exception:
            pass
    m = re.search(r"(PASS|FAIL)_[A-Z_]+", name)
    if m and not e.get("verdict"):
        e["verdict"] = m.group(0).rstrip("_")
    ev = os.path.join(d, "eval-result.json")
    if os.path.exists(ev):
        try:
            evd = json.load(open(ev, encoding="utf-8"))
            det = evd.get("details") or {}
            e.setdefault("verdict", det.get("kind"))
            if not e.get("verdict"):
                e["verdict"] = det.get("kind")
            e["summary"] = evd.get("summary", "")
            tr = evd.get("test_results") or {}
            if tr:
                e["passed_all"] = bool(tr.get("new_tests_passed") and tr.get("baseline_passed"))
        except Exception:
            pass

    def junit(path):
        try:
            cs = list(ET.parse(path).getroot().iter("testcase"))
        except Exception:
            return None
        return cs

    jn, jb = junit(os.path.join(d, "junit-new.xml")), junit(os.path.join(d, "junit-baseline.xml"))
    if jn is not None:
        e["new_total"] = len(jn)
        e["failed_tests"] = [c.get("name") for c in jn if c.find("failure") is not None or c.find("error") is not None]
        if "passed_all" not in e and jb is not None:
            bad_base = [c for c in jb if c.find("failure") is not None or c.find("error") is not None]
            e["passed_all"] = bool(jn) and not e["failed_tests"] and not bad_base
    e.setdefault("state", "current")

sel = [r for r in runs.values() if show_all or (r.get("state") or "current") == "current"]
sel.sort(key=lambda r: (str(r.get("agent")), r.get("seq") or 0))


def solved(r):
    v = str(r.get("verdict") or "").upper()
    if v.startswith("PASS"):
        return True
    if v.startswith("FAIL"):
        return False
    return bool(r.get("passed_all"))


def fmt(r):
    s = r.get("seq")
    w = r.get("windows")
    ws = "+".join(f"{round(x / 1000)}K" for x in w) if w else ""
    return (format(s, ",") if s is not None else "?"), ws


print(f"bar = {BAR:,}")
print(f"{'agent':6} {'solved':6} {'seq':>10} {'windows':14} cmp  fails   run")
for r in sel:
    f = r.get("failed_tests")
    ft = f"{len(f)}/{r.get('new_total')}" if f is not None else "-"
    s, ws = fmt(r)
    print(f"{str(r.get('agent')):6} {'yes' if solved(r) else 'no':6} {s:>10} {ws:14} {'Y' if r.get('compacted') else ' '}    "
          f"{ft:7} {r.get('label') or ''} {r.get('folder') or r['id']}")

fam = collections.Counter(t for r in sel for t in (r.get("failed_tests") or []))
failing = [r for r in sel if r.get("failed_tests")]
if fam:
    print("\nfailing new tests across runs (runs that failed it):")
    for t, n in fam.most_common(30):
        wall = "  <- every failing run: WALL? state it plainly or drop it" if n == len(failing) and n >= 3 else ""
        print(f"  {n:>2}  {t}{wall}")

orion = [r for r in sel if str(r.get("agent")).lower().startswith("orion")]
vega = [r for r in sel if str(r.get("agent")).lower().startswith("vega")]
o_s, v_s = [r for r in orion if solved(r)], [r for r in vega if solved(r)]
print(f"\nOrion runs={len(orion)} solves={len(o_s)}   Vega runs={len(vega)} solves={len(v_s)}")
issues, notes = [], []
unknown = [r for r in orion if r.get("seq") is None]
if unknown:
    notes.append(f"{len(unknown)} Orion runs without sequence length: add trajectory.json or runs-list.json")
if len(orion) < 4:
    issues.append(f"need >= 4 completed Orion runs (have {len(orion)})")
if orion and len(o_s) / len(orion) > 0.25:
    issues.append(f"Orion solves {len(o_s)}/{len(orion)} > 25%: too easy (fair test on what the solves skipped, or dilute)")
short = [r for r in o_s if r.get("seq") is not None and r["seq"] < BAR]
if short:
    issues.append("Orion solve(s) under the bar: " + ", ".join(f"{r.get('folder') or r['id']}={r['seq']:,}" for r in short)
                  + " -> blocks this version")
if not o_s and orion:
    known = [r["seq"] for r in orion if r.get("seq") is not None]
    if known and min(known) < BAR:
        issues.append(f"no Orion solve and shortest Orion run {min(known):,} < bar: Road W blocked")
    if not v_s and len(orion) >= 4:
        notes.append("0 Orion solves: buy Vega runs ONE at a time until one solves (stop-loss 4)")
if not o_s and not v_s and len(orion) >= 4 and len(vega) >= 4:
    issues.append("no solve after 4 Orion + 4 Vega: check walls / unfair tests / env before anything else")
road = "none yet"
if len(orion) >= 4 and len(o_s) >= 1 and not short and len(o_s) / len(orion) <= 0.25:
    road = "S (Orion solve(s) >= bar, <= 25%) - Vega not needed"
elif len(orion) >= 4 and not o_s and v_s and not any(i.startswith("no Orion solve") for i in issues):
    road = "W (all Orion >= bar, Vega solved)"
print("road:", road)
for i in issues:
    print("ISSUE", i)
for n in notes:
    print("NOTE ", n)
if road != "none yet" and not issues:
    print("Run criteria met. Next: Trial QA mock (skills/olympus-local-review), then Trial QA.")
for r in sel:
    v = str(r.get("verdict")).upper()
    if "UNDOCUMENTED" in v or "FALSE_PASS" in v:
        print(f"UNFAIR/FALSE-PASS signal: {r.get('folder') or r['id']} {r.get('verdict')} :: {str(r.get('summary', ''))[:300]}")
