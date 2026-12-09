#!/usr/bin/env -S python3 -I
"""Summarize an Olympus checks file: site/checks-view.json from scripts/fetch-info.py (= `shipd checks view --json`) or an older site export.

    python3 -I scripts/checks_summary.py <Checks.json> [--full]

Prints the readiness vector, every non-passing precheck item, the scope verdict, each dynamic check's verdict and
staleness, DQ requirementCount/majors, blocking + non-blocking items of SQ/TQ/RH, agent criteria and Trial QA.
"""
import json
import sys

path = sys.argv[1]
full = "--full" in sys.argv
d = json.load(open(path, encoding="utf-8"))


def short(s, n=220):
    s = " ".join(str(s).split())
    return s if full or len(s) <= n else s[: n - 3] + "..."


def items(report, key):
    v = (report or {}).get(key) or []
    return v if isinstance(v, list) else []


print(f"== {path}")
rd = d.get("readiness") or {}
if rd:
    print(f"canSubmit={rd.get('canSubmit')} canSubmitWithoutBypass={rd.get('canSubmitWithoutBypass')} "
          f"isBypassed={rd.get('isBypassed')} cooldown={rd.get('cooldownAppliesToProblem')}")
    for c in rd.get("criteria", []):
        mark = {"pass": "ok  ", "warn": "warn", "fail": "FAIL", "pending": "....", "blocked": "BLCK"}.get(str(c.get("status")).lower(), c.get("status"))
        stale = " (stale)" if c.get("stale") else ""
        print(f"  [{mark}] {c.get('label', c.get('id'))}: {short(c.get('detail', c.get('verdict', '')), 120)}{stale}")

print("\n-- prechecks")
for gid, g in (d.get("prechecks") or {}).items():
    if not isinstance(g, dict):
        continue
    st = g.get("status")
    print(f"  {gid}: {st}{' (stale)' if g.get('stale') else ''}")
    for c in g.get("checks", []) or []:
        cst = str(c.get("status", "")).upper()
        if cst not in ("PASS", "PASSED", "SUCCESS") or full:
            print(f"     - {cst}: {c.get('name', c.get('id'))}: {short(c.get('message') or c.get('details') or c.get('output') or '')}")

sg = d.get("scopeGate") or {}
if sg:
    run = sg.get("verdictRun") or sg.get("current") or {}
    out = run.get("output") or {}
    print(f"\n-- scope gate: latestVerdict={sg.get('latestVerdict')} fresh={sg.get('fresh')} freshPass={sg.get('freshPass')} "
          f"inFlight={sg.get('inFlight')} canRunDynamicChecks={sg.get('canRunDynamicChecks')}")
    if out.get("summary"):
        print("   ", short(out["summary"], 400))
    for f in out.get("findings") or []:
        print("    finding:", short(f if isinstance(f, str) else json.dumps(f), 300))

print("\n-- quality checks")
dc = d.get("dynamicChecks") or {}
for k, v in dc.items():
    if k.startswith("_") or not isinstance(v, dict):
        if k.startswith("_") and v not in (None, False):
            print(f"  {k} = {v}")
        continue
    out = v.get("output") or {}
    verdict = out.get("verdict") or v.get("status")
    print(f"  {k}: {verdict} status={v.get('status')}{' STALE' if v.get('stale') else ''} :: {short(out.get('summary') or out.get('message') or '', 160)}")
    ev = out.get("evaluation") or {}
    if ev:
        rc = ev.get("requirementCount")
        vb = ev.get("verdictBasis") or {}
        print(f"     requirementCount={rc} majors={vb.get('majors')} minors={vb.get('minors')} dropped={vb.get('dropped')}")
        for c in ev.get("comments") or []:
            print("     comment:", short(c if isinstance(c, str) else json.dumps(c), 400))
    ar = out.get("authorReport") or {}
    for sev in ("blocking", "notBlocking"):
        for it in items(ar, sev):
            txt = " ".join(it.get("text", [])) if isinstance(it.get("text"), list) else it.get("text", "")
            fields = "; ".join(f"{f.get('label')}: {f.get('value')}" for f in it.get("fields", []) or [])
            print(f"     {'BLOCKING' if sev == 'blocking' else 'note'} [{it.get('category')}/{it.get('severity')}] "
                  f"{short(txt, 400)}{' | ' + short(fields, 300) if fields else ''} @ {it.get('where', '')}")
    for key in ("offlineUidPassed", "newTestsPassed", "baselinePassed", "stable"):
        if key in out:
            print(f"     {key}={out[key]}")

ac = d.get("agentCriteria")
if ac:
    print(f"\n-- agent criteria: type={ac.get('currentSubmissionType')} allPassing={ac.get('allPassing')}")
    for c in ac.get("criteria", []) or []:
        print(f"   {c.get('id')}: {c.get('status')} {short(c.get('detail', ''), 160)}")

for key in ("trialQa", "fpReview"):
    t = d.get(key)
    if t:
        print(f"\n-- {key}: passed={t.get('passed')} state={t.get('state')} includedRuns={t.get('includedRuns')} "
              f"minWorkingRuns={t.get('minWorkingRuns')} canRun={t.get('canRun')} passesChangedSinceCheck={t.get('passesChangedSinceCheck')}")
        ar = (t.get("resultSummary") or {}).get("authorReport") or {}
        for sev in ("blocking", "notBlocking"):
            for it in items(ar, sev):
                txt = " ".join(it.get("text", [])) if isinstance(it.get("text"), list) else it.get("text", "")
                print(f"     {'BLOCKING' if sev == 'blocking' else 'note'} [{it.get('category')}] {short(txt, 300)}")
        rs = t.get("resultSummary")
        if isinstance(rs, list):
            for r in rs:
                print("    ", short(json.dumps(r), 300))

orc = d.get("orchestratorReview")
if orc:
    slots = orc.get("slots") or {}
    for s, v in slots.items():
        if v:
            o = v.get("output") or v
            print(f"\n-- orchestrator {s}: {short(o.get('verdict') or o.get('band') or o.get('summary') or '', 200)}")
