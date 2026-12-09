#!/usr/bin/env -S python3 -I
"""Static Olympus repo gate for one or more GitHub repositories.

    python3 -I scripts/repo_gate.py owner/repo [owner/repo ...] [--json]

Uses `gh api` when available (authenticated, higher rate limit), else the public REST API (GITHUB_TOKEN optional).
Checks: stars >= 500, not archived, commit in the last 12 months, allowed SPDX licence, language in the allowed set,
AI-tool folders at the root, an AGENTS.md / CLAUDE.md that tells AI agents to stop. The live site box (block list,
task caps) can only be checked by prechecks; this is the cheap first filter.
"""
import datetime
import json
import os
import shutil
import subprocess
import sys
import urllib.request

ALLOWED = set("""MIT BSL-1.0 Apache-2.0 Apache-2.0-Modified Apache-with-LLVM-Exception Apache-with-Runtime-Exception
CC-BY-1.0 CC-BY-2.0 CC-BY-2.5 CC-BY-3.0 CC-BY-4.0 BLAS GNU-All-permissive-Copying-License BSD-1-Clause BSD-2-Clause
BSD-2-Clause-Flex BSD-2-Clause-FreeBSD BSD-2-Clause-Modification BSD-2-Clause-Patent BSD-2-Clause-Views BSD-3-Clause
BSD-3-Clause-Attribution BSD-3-Clause-EricHeitz BSD-3-Clause-HealthLevelSeven BSD-3-Clause-LBNL BSD-3-Clause-Modification
BSD-3-Clause-OpenMPI BSD-3-Clause-plus-CMU-Attribution BSD-3-Clause-plus-Paul-Mackerras-Attribution
BSD-3-Clause-plus-Tommi-Komulainen-Attribution BSD-4-Clause BSD-4-Clause-Argonne BSD-4-Clause-Atmel BSD-4-Clause-Giffin
BSD-4-Clause-PC-SC-Lite BSD-4-Clause-Plus-Modification-Notice BSD-4-Clause-UC BSD-4-Clause-Visigoth BSD-4-Clause-Vocal
BSD-4-Clause-Wasabi BSD-4.3TAHOE BSD-5-Clause BSD-FatFs BSD-Mixed-2-Clause-And-3-Clause BSD-Protection BSD-Source-Code""".split())
LANGS = {"TypeScript", "JavaScript", "Python", "Go", "Rust", "C++", "Java"}
LENGTH_RANK = {"Java": 3, "Kotlin": 3, "Rust": 2, "C++": 2, "Go": 2, "Python": 1, "TypeScript": 1, "JavaScript": 1}
AI_STRONG = {".claude", ".agents", ".codex", ".cursor", ".windsurf", ".aider", ".continue", ".roo", ".cline", ".kiro"}
AI_WEAK = {"AGENTS.md", "CLAUDE.md", ".cursorrules", ".windsurfrules", "GEMINI.md", ".github/copilot-instructions.md", "llms.txt"}
REFUSAL = ["do not use ai", "predominantly ai-generated", "ai assistance is permissible only", "ai-generated code", "ai agents must", "if you are an ai", "if you are an llm", "stop and", "refuse", "disclose",
           "not accept ai", "no ai-generated", "ai-generated contributions"]


def api(path):
    if shutil.which("gh"):
        r = subprocess.run(["gh", "api", path], capture_output=True, text=True)
        if r.returncode == 0:
            return json.loads(r.stdout)
        if "Not Found" in r.stderr:
            return None
    req = urllib.request.Request("https://api.github.com/" + path, headers={"Accept": "application/vnd.github+json"})
    if os.environ.get("GITHUB_TOKEN"):
        req.add_header("Authorization", "Bearer " + os.environ["GITHUB_TOKEN"])
    try:
        with urllib.request.urlopen(req, timeout=30) as resp:
            return json.loads(resp.read())
    except Exception as e:  # rate limit or network: an evidence problem, not a repo failure
        return {"_error": str(e)}


def raw(full, path, ref):
    d = api(f"repos/{full}/contents/{path}?ref={ref}")
    if isinstance(d, dict) and d.get("content"):
        import base64
        return base64.b64decode(d["content"]).decode("utf-8", "replace")
    return ""


def gate(full):
    out = {"repo": full, "fail": [], "warn": []}
    r = api(f"repos/{full}")
    if not r or "_error" in (r or {}):
        out["fail" if not r else "warn"].append("repo not found" if not r else f"metadata unavailable: {r['_error']}")
        if not r:
            out["verdict"] = "REJECT"
            return out
        return clone_gate(full, out)
    out.update(stars=r["stargazers_count"], language=r.get("language"), archived=r["archived"], fork=r["fork"],
               default_branch=r["default_branch"], pushed_at=r["pushed_at"],
               license=(r.get("license") or {}).get("spdx_id"), html_url=r["html_url"], open_issues=r["open_issues_count"])
    if out["stars"] < 500:
        out["fail"].append(f"stars {out['stars']} < 500")
    if out["archived"]:
        out["fail"].append("archived")
    if out["language"] not in LANGS:
        out["fail"].append(f"language {out['language']} not allowed")
    lic = out["license"]
    if lic in (None, "NOASSERTION", "NONE"):
        out["warn"].append(f"licence not detected by GitHub ({lic}); read LICENSE by hand")
    elif lic not in ALLOWED:
        out["fail"].append(f"licence {lic} not in allowed list")
    commits = api(f"repos/{full}/commits?sha={out['default_branch']}&per_page=1")
    if isinstance(commits, list) and commits:
        out["head_sha"] = commits[0]["sha"]
        date = commits[0]["commit"]["committer"]["date"]
        out["last_commit"] = date
        dt = datetime.datetime.fromisoformat(date.replace("Z", "+00:00"))
        if (datetime.datetime.now(datetime.timezone.utc) - dt).days > 365:
            out["fail"].append(f"last commit {date} older than 12 months")
    root = api(f"repos/{full}/contents?ref={out['default_branch']}")
    names = {e["name"] for e in root} if isinstance(root, list) else set()
    strong = sorted(names & AI_STRONG)
    weak = sorted(n for n in AI_WEAK if n in names)
    gh = api(f"repos/{full}/contents/.github?ref={out['default_branch']}")
    if isinstance(gh, list) and any(e["name"] == "copilot-instructions.md" for e in gh):
        weak.append(".github/copilot-instructions.md")
    out["ai_folders"] = {"strong": strong, "weak": weak}
    if len(strong) >= 2 or (strong and weak):
        out["warn"].append(f"AI-tool markers at root: {strong + weak} - RISK, verify with a 0.5-token prechecks probe "
                           "(an accepted egglog task was pinned at a commit with .claude/ + CLAUDE.md)")
    elif strong or weak:
        out["warn"].append(f"AI-tool markers at root: {strong + weak}")
    for f in ("AGENTS.md", "CLAUDE.md", "CONTRIBUTING.md"):
        if f in names:
            txt = raw(full, f, out["default_branch"]).lower()
            hits = [w for w in REFUSAL if w in txt]
            if hits and f != "CONTRIBUTING.md":
                out["fail"].append(f"{f} addresses AI agents ({', '.join(hits)}) - park the repo")
            elif hits:
                out["warn"].append(f"CONTRIBUTING.md mentions AI policy ({', '.join(hits)}): read it")
    if out["fork"]:
        out["warn"].append("repository is a fork: confirm independent ownership")
    out["length_rank"] = LENGTH_RANK.get(out["language"], 0)
    out["verdict"] = "REJECT" if out["fail"] else ("CHECK" if out["warn"] else "ELIGIBLE")
    return out


def clone_gate(full, out):
    """Fallback when the API is unreachable: shallow clone and check what git can see (stars stay unknown)."""
    import tempfile
    tmp = tempfile.mkdtemp()
    dest = os.path.join(tmp, "r")
    r = subprocess.run(["git", "clone", "-q", "--depth", "50", "--filter=blob:limit=200k",
                        f"https://github.com/{full}", dest], capture_output=True, text=True, timeout=600)
    if r.returncode != 0:
        out["warn"].append("clone failed: " + r.stderr.strip()[:200])
        out["verdict"] = "HOLD"
        return out
    date = subprocess.run(["git", "-C", dest, "log", "-1", "--format=%cI"], capture_output=True, text=True).stdout.strip()
    out["last_commit"] = date
    out["head_sha"] = subprocess.run(["git", "-C", dest, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    dt = datetime.datetime.fromisoformat(date)
    if (datetime.datetime.now(datetime.timezone.utc) - dt).days > 365:
        out["fail"].append(f"last commit {date} older than 12 months")
    names = set(os.listdir(dest))
    lic_text = ""
    for n in sorted(names):
        if n.lower().startswith(("license", "licence", "copying")) and os.path.isfile(os.path.join(dest, n)):
            lic_text += open(os.path.join(dest, n), errors="replace").read(600)
    kinds = [k for k, pat in [("Apache-2.0", "Apache License"), ("MIT", "Permission is hereby granted"),
                              ("BSD", "Redistribution and use"), ("GPL/LGPL/AGPL (not allowed)", "GNU"),
                              ("MPL (not allowed)", "Mozilla Public"), ("BSL/BUSL (not allowed)", "Business Source")] if pat in lic_text]
    out["license"] = "+".join(kinds) or "unknown"
    if any("not allowed" in k for k in kinds):
        out["fail"].append(f"licence text: {out['license']}")
    strong = sorted(names & AI_STRONG)
    weak = sorted(n for n in AI_WEAK if n in names or os.path.exists(os.path.join(dest, n)))
    out["ai_folders"] = {"strong": strong, "weak": weak}
    if len(strong) >= 2 or (strong and weak):
        out["warn"].append(f"AI-tool markers at root: {strong + weak} - RISK, verify with a 0.5-token prechecks probe "
                           "(an accepted egglog task was pinned at a commit with .claude/ + CLAUDE.md)")
    elif strong or len(weak) >= 2:
        out["warn"].append(f"AI-tool markers at root: {strong + weak} (borderline for the repo box)")
    elif weak:
        out["warn"].append(f"AI-tool marker at root: {weak}")
    for f in ("AGENTS.md", "CLAUDE.md"):
        if f in names:
            txt = open(os.path.join(dest, f), errors="replace").read().lower()
            hits = [w for w in REFUSAL if w in txt]
            if hits:
                out["fail"].append(f"{f} restricts AI contributions ({', '.join(hits)}) - park the repo")
    out["warn"].append("stars unknown without API: read them on the GitHub page (>= 500 needed)")
    out["verdict"] = "REJECT" if out["fail"] else "CHECK (stars + language by hand)"
    shutil.rmtree(tmp, ignore_errors=True)
    return out


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    if not args:
        print(__doc__)
        sys.exit(2)
    res = [gate(a.strip("/").replace("https://github.com/", "")) for a in args]
    if "--json" in sys.argv:
        print(json.dumps(res, indent=1))
        return
    for o in res:
        print(f"{o['repo']}: {o.get('verdict', 'REJECT')}  stars={o.get('stars')} lang={o.get('language')} "
              f"licence={o.get('license')} last_commit={o.get('last_commit', '?')[:10]} length_rank={o.get('length_rank')} "
              f"head={o.get('head_sha', '?')[:12]}")
        for f in o["fail"]:
            print("   FAIL", f)
        for w in o["warn"]:
            print("   WARN", w)


main()
