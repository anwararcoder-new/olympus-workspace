#!/usr/bin/env -S python3 -I
"""Run every Olympus check that can run on your own machine, before you upload anything.

    python3 -I scripts/local_check.py run <problem-dir> [--quick | --full] [--flaky N] [--no-docker] [--rebuild] [--pull]
    python3 -I scripts/local_check.py candidate <problem-dir> <patch> [--label NAME]
    python3 -I scripts/local_check.py mocks <problem-dir>
    python3 -I scripts/local_check.py record <problem-dir> <DQ|SQ|RH|TQ|FAIR|TRIALQA> <pass|fail> [--note TEXT]
    python3 -I scripts/local_check.py mark-uploaded <problem-dir>

run        static gates (files, description lint, ledger, patches + leak scan, Dockerfile, test.sh) and docker gates
           (build from a clean pin-only checkout, Verify Tests, Verify Solution, Flakiness, image hygiene, runtime,
           and with --full a no-cache rebuild). Writes <problem>/site/local-check/{report.md,summary.json,history.tsv}.
           --quick: one run per cell.  default: 3 runs per cell.  --full: 6 runs per cell (like the site) + rebuild.
candidate  apply test.patch + <patch> in the image and run `new` and `base`: per-test results. Use it for mutants
           (Test Quality family sweeps) and for the fair-task solve probe.
mocks      which local AI mocks (DQ/SQ/RH/TQ/FAIR) are current for the files as they are now, and which are stale.
record     store a mock verdict against the current input bytes (a later edit to its inputs makes it stale again).
mark-uploaded  remember the current bytes as "what the site has"; later reports list which site checks a new
           upload would make stale (reference/platform.md section 2).

Nothing here talks to shipd.ai. Exit code 0 only when every gate that ran is PASS (WARN allowed).
"""
import argparse
import datetime
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import xml.etree.ElementTree as ET

KIT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIELDS = ["Title.txt", "Category.txt", "meta.md", "test.patch", "solution.patch", "Dockerfile", "Base Commit.txt"]
MOCKS = {  # mock -> input files whose bytes it judged (mirrors what stales the real check)
    "DQ": ["Title.txt", "Category.txt", "meta.md"],
    "SQ": ["meta.md", "solution.patch"],
    "RH": ["meta.md", "test.patch", "Dockerfile"],
    "TQ": ["meta.md", "test.patch", "solution.patch"],
    "FAIR": ["meta.md", "test.patch", "Dockerfile"],
    "TRIALQA": ["meta.md", "test.patch", "solution.patch"],
}
REQUIRED_MOCKS = ["DQ", "SQ", "RH", "TQ"]
STALE_BY_FIELD = {  # reference/platform.md section 2
    "meta.md": "Prechecks, Scope Gate, DQ, SQ, RH, TQ and ALL runs (runs cannot be re-evaluated after a description edit)",
    "Title.txt": "Prechecks, Scope Gate, DQ, SQ, RH, TQ and ALL runs",
    "Category.txt": "Prechecks, Scope Gate, DQ, SQ, RH, TQ and ALL runs",
    "test.patch": "Prechecks, Verify Tests, Verify Solution, Flakiness, RH, TQ; runs can be re-graded with Re-evaluation; SQ stays",
    "solution.patch": "Prechecks, Verify Solution, Flakiness, SQ, TQ; rollouts go back to pending",
    "Dockerfile": "Build Image and everything executed on it (VT, VS, Flakiness, SQ, RH, TQ, runs)",
    "Base Commit.txt": "everything (new base commit = new problem)",
}
VALID_CATEGORIES = {"feature_request", "bug_fix", "refactor", "performance", "feature", "bug"}

RESULTS = []  # (gate, status, detail)


def gate(name, status, detail=""):
    RESULTS.append((name, status, detail.strip()))
    mark = {"PASS": "PASS", "WARN": "WARN", "FAIL": "FAIL", "SKIP": "SKIP"}[status]
    print(f"[{mark}] {name}" + (f": {detail.strip().splitlines()[0][:200]}" if detail.strip() else ""), flush=True)


def sh(cmd, cwd=None, timeout=None, env=None):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout, env=env,
                       encoding="utf-8", errors="replace")
    return p.returncode, (p.stdout or "") + (p.stderr or "")


def read(p, default=""):
    try:
        with open(p, encoding="utf-8", errors="replace") as fh:
            return fh.read()
    except OSError:
        return default


def sha(path):
    try:
        with open(path, "rb") as fh:
            return hashlib.sha256(fh.read()).hexdigest()
    except OSError:
        return "missing"


def inputs_hash(d, files):
    h = hashlib.sha256()
    for f in files:
        h.update(f"{f}:{sha(os.path.join(d, f))}\n".encode())
    return h.hexdigest()[:16]


def state_dir(d):
    p = os.path.join(d, "site", "local-check")
    os.makedirs(p, exist_ok=True)
    return p


def load_json(p, default):
    try:
        with open(p, encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return default


def save_json(p, obj):
    with open(p, "w", encoding="utf-8") as fh:
        json.dump(obj, fh, indent=2, sort_keys=True)


def slug(d):
    return re.sub(r"[^a-z0-9]+", "-", os.path.basename(os.path.abspath(d)).lower()).strip("-") or "problem"


# ---------------------------------------------------------------- static gates

def static_gates(d):
    missing = [f for f in FIELDS if not os.path.exists(os.path.join(d, f))]
    if missing:
        gate("S1 files", "FAIL", "missing: " + ", ".join(missing))
    else:
        pin = read(os.path.join(d, "Base Commit.txt")).strip()
        cat = read(os.path.join(d, "Category.txt")).strip()
        title = read(os.path.join(d, "Title.txt")).strip()
        bad = []
        if not re.fullmatch(r"[0-9a-f]{40}", pin):
            bad.append("Base Commit.txt is not a 40-hex sha")
        if not title:
            bad.append("Title.txt empty")
        if cat and cat not in VALID_CATEGORIES:
            bad.append(f"Category '{cat}' looks unusual (check the site's list)")
        if not os.path.isdir(os.path.join(d, "repo", ".git")):
            bad.append("repo/ is not a git checkout")
        gate("S1 files", "FAIL" if any("40-hex" in b or "empty" in b or "git checkout" in b for b in bad) else ("WARN" if bad else "PASS"),
             "; ".join(bad) or "all upload files present")

    if os.path.exists(os.path.join(d, "meta.md")):
        rc, out = sh([sys.executable, "-I", os.path.join(KIT, "scripts", "desc_lint.py"), os.path.join(d, "meta.md")])
        fails = [l for l in out.splitlines() if l.startswith("FAIL")]
        warns = [l for l in out.splitlines() if l.startswith("WARN")]
        gate("S2 description lint", "FAIL" if rc else ("WARN" if warns else "PASS"),
             "\n".join(fails or warns) or out.strip().splitlines()[-1] if out.strip() else "")
    if os.path.exists(os.path.join(d, "test.patch")) and os.path.exists(os.path.join(d, "solution.patch")):
        rc, out = sh(["bash", os.path.join(KIT, "scripts", "verify_patches.sh"), d])
        fails = [l for l in out.splitlines() if l.startswith(("FAIL", "BLOCK"))]
        warns = [l for l in out.splitlines() if l.startswith("WARN")]
        gate("S4 patches + leak scan", "FAIL" if rc else ("WARN" if warns else "PASS"),
             "\n".join(fails or warns) or "patches apply, compose both ways, trees match, no leaks")

    dockerfile_static(d)
    testsh_static(d)


def ledger_gate(d):
    if not os.path.exists(os.path.join(d, "LEDGER.md")):
        gate("S3 ledger (<=10 requirements, rule matrix)", "WARN", "no LEDGER.md")
        return
    cmd = [sys.executable, "-I", os.path.join(KIT, "scripts", "ledger_check.py"), d]
    xml = os.path.join(state_dir(d), "cells", "test-new-1.xml")
    ids_note = ""
    if os.path.exists(xml):  # the real authored ids, from the Verify Tests cell of this run
        names = sorted({c.get("name") for c in ET.parse(xml).getroot().iter("testcase")})
        idp = os.path.join(state_dir(d), "authored-ids.txt")
        with open(idp, "w", encoding="utf-8") as fh:
            fh.write("\n".join(names) + "\n")
        cmd += ["--ids", idp]
        ids_note = f" ({len(names)} authored ids from this run)"
    rc, out = sh(cmd)
    lines = [l for l in out.splitlines() if l.startswith(("FAIL", "WARN"))]
    gate("S3 ledger (<=10 requirements, rule matrix)" + ids_note, "FAIL" if rc else ("WARN" if lines else "PASS"),
         "\n".join(lines) or out.strip())


def dockerfile_static(d):
    text = read(os.path.join(d, "Dockerfile"))
    if not text:
        return
    lines = [l.strip() for l in re.sub(r"\\\n", " ", text).splitlines() if l.strip() and not l.strip().startswith("#")]
    fails, warns = [], []
    froms = [l for l in lines if l.upper().startswith("FROM ")]
    if not froms or "olympus-base-" not in froms[0]:
        fails.append("first FROM is not public.ecr.aws/d3j8x8q7/olympus-base-<lang>")
    if not any(re.match(r"(?i)WORKDIR\s+/app\s*$", l) for l in lines):
        fails.append("no WORKDIR /app")
    if not any(re.match(r"(?i)COPY\s+\.\s+\.", l) for l in lines):
        warns.append("no `COPY . .`")
    if not lines or not re.match(r'(?i)CMD\s+\[\s*"/bin/bash"\s*\]', lines[-1]):
        warns.append('last line is not CMD ["/bin/bash"]')
    for l in lines:
        if re.match(r"(?i)(USER|ENTRYPOINT)\s", l):
            fails.append(f"remove `{l[:40]}` (the platform runs as uid 1000 itself)")
    runs = " ".join(l for l in lines if l.upper().startswith("RUN "))
    if re.search(r"\b(go test|pytest|gradlew\S*\s+(\S+\s+)*test\b(?!-)|mvn\S*\s+(\S+\s+)*test\b(?!-)|npm (run )?test|ctest|cargo (nextest run|test)(?!.*--no-run))", runs):
        fails.append("a RUN line executes tests (compile-only is fine)")
    if "a+rwx" not in runs.lower():
        warns.append("no `chmod -R a+rwX /app ...` (uid 1000 must write /app and tool caches)")
    if re.search(r"\b(curl|wget)\b", runs) and "sha256" not in runs:
        warns.append("download without a checksum (rebuild-safe wants checksummed fetches)")
    if re.search(r"\bgit (clone|fetch|pull)\b", runs):
        warns.append("git clone/fetch in the build (can bring refs past the pin = cheat path)")
    if re.search(r"pip3? install (?!-e)(?![^&;]*==)[^&;]*", runs) and "-r " not in runs:
        warns.append("pip install without pinned versions")
    for f in froms[1:]:
        if f.endswith(":latest"):
            warns.append(f"unpinned stage image: {f}")
    gate("S5 Dockerfile guidelines", "FAIL" if fails else ("WARN" if warns else "PASS"), "\n".join(fails + warns))


def testsh_static(d):
    """test.sh lives in test.patch; read it from the patch's added lines."""
    patch = read(os.path.join(d, "test.patch"))
    m = re.search(r"^diff --git a/test\.sh b/test\.sh\n(.*?)(?=^diff --git |\Z)", patch, re.M | re.S)
    if not m:
        gate("S6 test.sh contract", "FAIL", "test.patch does not add test.sh at the repo root")
        return
    body = "\n".join(l[1:] for l in m.group(1).splitlines() if l.startswith("+") and not l.startswith("+++"))
    fails, warns = [], []
    if not body.startswith("#!"):
        fails.append("no shebang")
    if "output_path" not in body:
        fails.append("does not handle --output_path")
    if not re.search(r"\bbase\b", body) or not re.search(r"\bnew\b", body):
        fails.append("no base/new modes")
    if re.search(r"\b(pip3? install|apt-get|apt install|npm (i|install|ci)\b|go get|go mod download|cargo (install|fetch)|curl|wget)\b", body):
        fails.append("installs or downloads at test time (prechecks: no installs; the grader runs offline)")
    if re.search(r"^\s*set -[a-z]*e", body, re.M):
        warns.append("`set -e`: make sure the JUnit report is still written when tests fail (no fail-fast)")
    gate("S6 test.sh contract", "FAIL" if fails else ("WARN" if warns else "PASS"), "\n".join(fails + warns))


# ---------------------------------------------------------------- docker helpers

def docker_ok():
    if not shutil.which("docker"):
        return False, "docker not installed"
    rc, out = sh(["docker", "info", "--format", "{{.ServerVersion}}"], timeout=60)
    return rc == 0, out.strip()


def scratch_root():
    # Docker Desktop shares $HOME by default, so keep bind-mounted files there.
    root = os.path.join(os.path.expanduser("~"), ".cache", "olympus-local-check")
    os.makedirs(root, exist_ok=True)
    return tempfile.mkdtemp(dir=root)


def image_inputs(d):
    return inputs_hash(d, ["Dockerfile", "Base Commit.txt"])


def build_image(d, tag, rebuild=False, pull=False, no_cache=False, log_name="build.log"):
    want = image_inputs(d)
    if not rebuild and not no_cache:
        rc, out = sh(["docker", "image", "inspect", "-f", '{{index .Config.Labels "olympus.inputs"}}', tag])
        if rc == 0 and out.strip() == want:
            return True, f"reused image {tag} (Dockerfile and pin unchanged)", None
    pin = read(os.path.join(d, "Base Commit.txt")).strip()
    tmp = scratch_root()
    ctx = os.path.join(tmp, "ctx")
    # Pin-only context: the image's .git holds the pinned history and nothing newer (like a clean pinned checkout).
    steps = [["git", "init", "-q", ctx],
             ["git", "-C", ctx, "fetch", "-q", "--no-tags", os.path.join(os.path.abspath(d), "repo"), pin],
             ["git", "-C", ctx, "checkout", "-q", "--detach", "FETCH_HEAD"]]
    for s in steps:
        rc, out = sh(s)
        if rc:
            shutil.rmtree(tmp, ignore_errors=True)
            return False, "could not make a clean pinned checkout: " + out[-400:], None
    sh(["git", "-C", ctx, "config", "core.fileMode", "true"])
    cmd = ["docker", "build", "-f", os.path.join(os.path.abspath(d), "Dockerfile"), "-t", tag,
           "--label", f"olympus.inputs={want}"]
    if no_cache:
        cmd.append("--no-cache")
    if pull:
        cmd.append("--pull")
    t0 = time.time()
    rc, out = sh(cmd + [ctx])
    secs = time.time() - t0
    logp = os.path.join(state_dir(d), log_name)
    with open(logp, "w", encoding="utf-8") as fh:
        fh.write(out)
    shutil.rmtree(tmp, ignore_errors=True)
    if rc:
        return False, "docker build failed:\n" + "\n".join(out.splitlines()[-25:]), secs
    return True, f"built {tag} in {secs:.0f}s (log: site/local-check/{log_name})", secs


def junit(path):
    try:
        root = ET.parse(path).getroot()
    except Exception:
        return None
    res = {}
    for c in root.iter("testcase"):
        key = f"{c.get('classname', '')}::{c.get('name')}"
        if c.find("failure") is not None or c.find("error") is not None:
            st = "fail"
        elif c.find("skipped") is not None:
            st = "skip"
        else:
            st = "pass"
        res[key] = st
    return res


def run_cell(d, tag, patches, mode, label, extra=None):
    """Fresh container, --network none, uid 1000, apply patches, ./test.sh --output_path ... <mode>."""
    tmp = scratch_root()
    pdir = os.path.join(tmp, "patches")
    odir = os.path.join(tmp, "out")
    os.makedirs(pdir)
    os.makedirs(odir)
    os.chmod(odir, 0o777)
    names = []
    for p in patches:
        src = p if os.path.isabs(p) else os.path.join(d, p)
        name = os.path.basename(src)
        shutil.copy(src, os.path.join(pdir, name))
        names.append(name)
    os.chmod(pdir, 0o755)
    for n in names:
        os.chmod(os.path.join(pdir, n), 0o644)
    applies = " && ".join(f"git -c safe.directory='*' apply /patches/{n}" for n in names) or "true"
    script = f"( {applies} ) || exit 97; ./test.sh --output_path /out/report.xml {mode}"
    cmd = ["docker", "run", "--rm", "--network", "none", "--user", "1000:1000",
           "-v", f"{pdir}:/patches:ro", "-v", f"{odir}:/out", "-w", "/app", tag, "bash", "-c", script]
    t0 = time.time()
    rc, out = sh(cmd)
    secs = time.time() - t0
    rep = os.path.join(odir, "report.xml")
    res = junit(rep) if os.path.exists(rep) else None
    keep = os.path.join(state_dir(d), "cells")
    os.makedirs(keep, exist_ok=True)
    if os.path.exists(rep):
        shutil.copy(rep, os.path.join(keep, f"{label}.xml"))
    with open(os.path.join(keep, f"{label}.log"), "w", encoding="utf-8") as fh:
        fh.write(out)
    shutil.rmtree(tmp, ignore_errors=True)
    return {"rc": rc, "res": res, "secs": secs, "tail": "\n".join(out.splitlines()[-15:])}


def summarize(res):
    if not res:
        return "no JUnit report"
    n = len(res)
    f = sum(1 for v in res.values() if v == "fail")
    s = sum(1 for v in res.values() if v == "skip")
    return f"cases={n} failed={f} skipped={s} passed={n - f - s}"


# ---------------------------------------------------------------- docker gates

def docker_gates(d, flaky, full, rebuild, pull):
    ok, info = docker_ok()
    if not ok:
        gate("D0 docker", "SKIP", f"docker is not usable here ({info[:120]}); run this on your machine with Docker running")
        return
    tag = f"olympus-check-{slug(d)}"
    built, msg, _ = build_image(d, tag, rebuild=rebuild, pull=pull)
    if not built:
        gate("D1 build image", "FAIL", msg)
        return
    blog = read(os.path.join(state_dir(d), "build.log"))
    if re.search(r"(Tests run: \d+|test result: |^--- (PASS|FAIL)|=+ \d+ passed)", blog, re.M):
        gate("D1 build image", "WARN", msg + "\nthe build log looks like tests ran during the build")
    else:
        gate("D1 build image", "PASS", msg)

    runs = max(1, flaky)
    cells = [("test-base", ["test.patch"], "base", "pass"),
             ("test-new", ["test.patch"], "new", "red"),
             ("combined-base", ["test.patch", "solution.patch"], "base", "pass"),
             ("combined-new", ["test.patch", "solution.patch"], "new", "pass")]
    first, history, slow = {}, {}, []
    for label, patches, mode, expect in cells:
        history[label] = []
        for i in range(runs):
            r = run_cell(d, tag, patches, mode, f"{label}-{i + 1}")
            history[label].append(r)
            if r["secs"] > 1200:
                slow.append(f"{label} run {i + 1}: {r['secs']:.0f}s")
            if i == 0:
                first[label] = r
            if r["rc"] == 97 or r["rc"] >= 125 or not r["res"]:
                break  # harness error: no point repeating
    # Verify Tests
    vt = []
    tb, tn = first["test-base"], first["test-new"]
    if tb["rc"] == 97 or tn["rc"] == 97:
        vt.append("test.patch did not apply inside the image (as uid 1000)")
    for lab, r in (("test-base", tb), ("test-new", tn)):
        if r["rc"] >= 125 or not r["res"]:
            vt.append(f"{lab}: rc={r['rc']} and no usable JUnit report (docker/harness error)\n{r['tail']}")
    if not vt:
        if tb["rc"] != 0 or any(v == "fail" for v in tb["res"].values()):
            vt.append(f"base must pass without the solution: rc={tb['rc']} {summarize(tb['res'])}")
        passing = [k for k, v in tn["res"].items() if v != "fail"]
        if tn["rc"] == 0:
            vt.append(f"new must fail without the solution, rc=0 {summarize(tn['res'])}")
        if passing:
            vt.append("new tests that PASS without the solution (each authored test must be red on the clean repo): "
                      + ", ".join(passing[:12]))
    gate("D2 Verify Tests (base green, new all red without solution)", "FAIL" if vt else "PASS",
         "\n".join(vt) or f"base {summarize(tb['res'])} | new {summarize(tn['res'])}")
    # Verify Solution
    vs = []
    for lab in ("combined-base", "combined-new"):
        r = first[lab]
        if r["rc"] == 97:
            vs.append(f"{lab}: patches did not apply together inside the image")
        elif r["rc"] >= 125 or not r["res"]:
            vs.append(f"{lab}: rc={r['rc']} and no usable JUnit report\n{r['tail']}")
        elif r["rc"] != 0 or any(v == "fail" for v in r["res"].values()):
            fl = [k for k, v in r["res"].items() if v == "fail"]
            vs.append(f"{lab}: rc={r['rc']} failing: {', '.join(fl[:12])}")
    if not vs and first["test-new"]["res"] and first["combined-new"]["res"]:
        lost = set(first["test-new"]["res"]) - set(first["combined-new"]["res"])
        if lost:
            vs.append("tests present without the solution but missing with it: " + ", ".join(sorted(lost)[:10]))
    skipped = [k for k, v in (first["combined-new"]["res"] or {}).items() if v == "skip"]
    gate("D3 Verify Solution (base + new green with solution, offline, uid 1000)", "FAIL" if vs else ("WARN" if skipped else "PASS"),
         "\n".join(vs) or (f"skipped with solution: {', '.join(skipped[:10])}" if skipped else
                           f"base {summarize(first['combined-base']['res'])} | new {summarize(first['combined-new']['res'])}"))
    # Flakiness
    if runs < 2:
        gate("D4 Flakiness", "SKIP", "--quick: one run per cell (use the default or --full before uploading)")
    else:
        flips = []
        for lab, rs in history.items():
            seen = {}
            for r in rs:
                for k, v in (r["res"] or {}).items():
                    seen.setdefault(k, set()).add(v)
            rcs = {r["rc"] for r in rs}
            flips += [f"{lab}: {k} -> {sorted(v)}" for k, v in seen.items() if len(v) > 1]
            if len(rcs) > 1:
                flips.append(f"{lab}: exit codes differ across runs {sorted(rcs)}")
            counts = {len(r["res"] or {}) for r in rs}
            if len(counts) > 1:
                flips.append(f"{lab}: number of cases differs across runs {sorted(counts)}")
        gate(f"D4 Flakiness ({runs} runs per cell, site does 6)", "FAIL" if flips else "PASS",
             "\n".join(flips[:20]) or "identical per-test results in every run")
    # Image hygiene
    pin = read(os.path.join(d, "Base Commit.txt")).strip()
    probe = ("cd /app; echo HEAD=$(git -c safe.directory='*' rev-parse HEAD 2>/dev/null); "
             "echo REFS=$(git -c safe.directory='*' for-each-ref --format='%(refname)' 2>/dev/null | tr '\\n' ' '); "
             "echo EXTRA=$(git -c safe.directory='*' rev-list --all --not HEAD 2>/dev/null | wc -l); "
             "echo STASH=$(git -c safe.directory='*' stash list 2>/dev/null | wc -l); "
             "echo UNWRITABLE=$(find /app -xdev ! -writable ! \\( -path '*/.git/objects/*' -user 1000 \\) 2>/dev/null "
             "| head -5 | tr '\\n' ' '); "  # git keeps its object files read-only; their owner still replaces them
             "echo DIRTY=$(git -c safe.directory='*' status --porcelain --untracked-files=no 2>/dev/null | head -5 | tr '\\n' ' ')")
    rc, out = sh(["docker", "run", "--rm", "--network", "none", "--user", "1000:1000", tag, "bash", "-c", probe])
    kv = dict(l.split("=", 1) for l in out.splitlines() if "=" in l)
    hy, hw = [], []
    if kv.get("HEAD", "") and kv.get("HEAD") != pin:
        hy.append(f"image HEAD {kv.get('HEAD')[:12]} is not the pin {pin[:12]}")
    if not kv.get("HEAD"):
        hw.append("no git repository in /app (fine only if the tests do not need git)")
    if kv.get("EXTRA", "0").strip() not in ("", "0"):
        hy.append(f"{kv['EXTRA'].strip()} commits reachable in the image that are not ancestors of the pin (future history = cheat path)")
    refs = [r for r in kv.get("REFS", "").split() if r and not r.startswith("refs/heads/")]
    if refs:
        hw.append("refs besides local branches: " + " ".join(refs[:6]))
    if kv.get("STASH", "0").strip() not in ("", "0"):
        hy.append("git stash entries in the image")
    if kv.get("UNWRITABLE", "").strip():
        hy.append("not writable by uid 1000: " + kv["UNWRITABLE"].strip())
    if kv.get("DIRTY", "").strip():
        hw.append("tracked files changed by the build: " + kv["DIRTY"].strip())
    gate("D5 image hygiene (pin only, no future refs, uid 1000 writable)", "FAIL" if hy else ("WARN" if hw else "PASS"),
         "\n".join(hy + hw) or "HEAD = pin, no history past the pin, /app writable by uid 1000")
    # Runtime
    worst = max((r["secs"] for rs in history.values() for r in rs), default=0)
    gate("D6 runtime", "WARN" if slow else "PASS",
         ("slow cells: " + "; ".join(slow)) if slow else f"slowest cell {worst:.0f}s")
    # Rebuild-safe
    if full:
        rtag = tag + "-rebuild"
        built, msg, _ = build_image(d, rtag, no_cache=True, pull=pull, log_name="rebuild.log")
        if not built:
            gate("D7 rebuild-safe (no-cache rebuild)", "FAIL", msg)
        else:
            r = run_cell(d, rtag, ["test.patch", "solution.patch"], "new", "rebuild-combined-new")
            same = r["res"] == first["combined-new"]["res"] and r["rc"] == first["combined-new"]["rc"]
            gate("D7 rebuild-safe (no-cache rebuild" + (" + pull" if pull else "") + ")", "PASS" if same else "FAIL",
                 "rebuilt from scratch, same results" if same else
                 f"different results after a clean rebuild: rc={r['rc']} {summarize(r['res'])}")
            sh(["docker", "rmi", "-f", rtag])
    else:
        gate("D7 rebuild-safe (no-cache rebuild)", "SKIP", "runs with --full")


# ---------------------------------------------------------------- mocks / upload state

def mocks_table(d):
    st = load_json(os.path.join(state_dir(d), "mocks.json"), {})
    rows = []
    for m, files in MOCKS.items():
        h = inputs_hash(d, files)
        rec = st.get(m)
        if not rec:
            status = "MISSING"
        elif rec.get("inputs") != h:
            status = "STALE"
        else:
            status = rec.get("result", "?").upper()
        rows.append((m, status, rec.get("date", "") if rec else "", (rec or {}).get("note", ""), files))
    return rows


def mocks_gate(d):
    rows = mocks_table(d)
    bad = [f"{m}: {s}" for m, s, *_ in rows if m in REQUIRED_MOCKS and s != "PASS"]
    opt = [f"{m}: {s}" for m, s, *_ in rows if m not in REQUIRED_MOCKS and s not in ("PASS", "MISSING")]
    gate("M  local AI mocks (DQ, SQ, RH, TQ on the current bytes)", "FAIL" if bad else ("WARN" if opt else "PASS"),
         "; ".join(bad + opt) + ("\nrun the olympus-local-review skill for these, then `local_check.py record`" if bad else ""))


def upload_diff(d):
    up = load_json(os.path.join(state_dir(d), "uploaded.json"), None)
    if not up:
        return None
    changed = [f for f in FIELDS if up.get("files", {}).get(f) != sha(os.path.join(d, f))]
    return up, changed


def write_report(d, mode):
    sd = state_dir(d)
    fp = inputs_hash(d, FIELDS)
    fails = [r for r in RESULTS if r[1] == "FAIL"]
    docker_skipped = any(g.startswith("D0") and st == "SKIP" for g, st, _ in RESULTS)
    if fails:
        verdict = f"NOT READY ({len(fails)} failing)"
    elif docker_skipped:
        verdict = "NOT PROVEN (the Docker gates did not run; start Docker and run again)"
    elif mode == "quick":
        verdict = "QUICK PASS (one run per cell; run the default or --full before uploading)"
    else:
        verdict = "LOCAL GREEN"
    now = datetime.datetime.now().strftime("%Y-%m-%d %H:%M")
    lines = [f"# Local check: {os.path.basename(os.path.abspath(d))}", "",
             f"{now} · mode {mode} · upload fingerprint `{fp}` · **{verdict}**", "",
             "| Gate | Status | Detail |", "|---|---|---|"]
    for g, s, det in RESULTS:
        lines.append(f"| {g} | {s} | {det.replace(chr(10), '<br>').replace('|', '/')[:700]} |")
    lines += ["", "## Mocks", "", "| Mock | Status | Date | Note | Judges |", "|---|---|---|---|---|"]
    for m, s, dt, note, files in mocks_table(d):
        lines.append(f"| {m}{'' if m in REQUIRED_MOCKS else ' (optional)'} | {s} | {dt} | {note[:120]} | {', '.join(files)} |")
    ud = upload_diff(d)
    lines += ["", "## If you upload now"]
    if ud is None:
        lines.append("No upload recorded yet (`local_check.py mark-uploaded` after each upload).")
    else:
        up, changed = ud
        if not changed:
            lines.append(f"Nothing changed since the upload of {up.get('date')}.")
        else:
            lines.append(f"Changed since the upload of {up.get('date')}: {', '.join(changed)}.")
            for f in changed:
                lines.append(f"- {f}: stales {STALE_BY_FIELD.get(f, '?')}")
    lines += ["", "Not measurable locally: Scope Gate, the real Orion/Vega sequence length, Long Orion runs and the",
              "Orion solve rate. Use the Stage-00 forecast, the FAIR solve probe and the purchase order in PLAYBOOK step 9-10."]
    with open(os.path.join(sd, "report.md"), "w", encoding="utf-8") as fh:
        fh.write("\n".join(lines) + "\n")
    save_json(os.path.join(sd, "summary.json"),
              {"date": now, "mode": mode, "fingerprint": fp, "verdict": verdict,
               "gates": [{"gate": g, "status": s, "detail": det} for g, s, det in RESULTS]})
    hist = os.path.join(sd, "history.tsv")
    new = not os.path.exists(hist)
    with open(hist, "a", encoding="utf-8") as fh:
        if new:
            fh.write("date\tmode\tfingerprint\tverdict\tfailing\n")
        fh.write(f"{now}\t{mode}\t{fp}\t{verdict}\t{'; '.join(g for g, s, _ in RESULTS if s == 'FAIL')}\n")
    print(f"\n{verdict}  (fingerprint {fp})  report: {os.path.relpath(os.path.join(sd, 'report.md'))}")
    return 0 if verdict == "LOCAL GREEN" else (1 if fails else 3)


# ---------------------------------------------------------------- commands

def cmd_run(a):
    d = os.path.abspath(a.problem)
    mode = "full" if a.full else ("quick" if a.quick else "standard")
    flaky = a.flaky if a.flaky is not None else (6 if a.full else (1 if a.quick else 3))
    print(f"== local check {os.path.basename(d)} ({mode}, {flaky} run(s) per cell)")
    static_gates(d)
    if a.no_docker:
        gate("D0 docker", "SKIP", "--no-docker")
    elif any(s == "FAIL" for g, s, _ in RESULTS if g.startswith(("S1", "S4"))):
        gate("D0 docker", "SKIP", "fix S1/S4 first (files or patches broken)")
    else:
        if os.path.isdir(os.path.join(state_dir(d), "cells")):
            shutil.rmtree(os.path.join(state_dir(d), "cells"))  # no stale reports from an earlier round
        docker_gates(d, flaky, a.full, a.rebuild, a.pull)
    ledger_gate(d)
    mocks_gate(d)
    return write_report(d, mode)


def cmd_candidate(a):
    d = os.path.abspath(a.problem)
    ok, info = docker_ok()
    if not ok:
        print(f"docker is not usable here: {info[:200]}")
        return 3
    tag = f"olympus-check-{slug(d)}"
    built, msg, _ = build_image(d, tag)
    print(msg)
    if not built:
        return 1
    patch = os.path.abspath(a.patch)
    label = a.label or re.sub(r"[^A-Za-z0-9_.-]+", "-", os.path.basename(patch))
    out = {}
    for mode in ("new", "base"):
        r = run_cell(d, tag, ["test.patch", patch], mode, f"candidate-{label}-{mode}")
        if r["rc"] == 97:
            print(f"{mode}: the candidate patch does not apply on top of test.patch")
            return 1
        out[mode] = r
        fl = sorted(k for k, v in (r["res"] or {}).items() if v == "fail")
        print(f"{mode}: rc={r['rc']} {summarize(r['res'])}")
        for k in fl:
            print(f"   FAIL {k}")
    killed = out["new"]["rc"] != 0 or out["base"]["rc"] != 0
    print(f"\nCANDIDATE {'REJECTED by the tests' if killed else 'PASSES every test'} "
          f"(as a mutant: {'killed' if killed else 'SURVIVED'}; as a solve probe: {'fail' if killed else 'pass'})")
    rec = os.path.join(state_dir(d), "candidates.tsv")
    with open(rec, "a", encoding="utf-8") as fh:
        fh.write(f"{datetime.datetime.now():%Y-%m-%d %H:%M}\t{label}\t{inputs_hash(d, ['test.patch'])}\t"
                 f"{'killed' if killed else 'survived'}\t"
                 f"{','.join(sorted(k for m in out.values() for k, v in (m['res'] or {}).items() if v == 'fail'))[:500]}\n")
    return 0


def cmd_mocks(a):
    d = os.path.abspath(a.problem)
    for m, s, dt, note, files in mocks_table(d):
        print(f"{m:8} {s:8} {dt:16} {'required' if m in REQUIRED_MOCKS else 'optional':9} judges {', '.join(files)}"
              + (f"  ({note})" if note else ""))
    todo = [m for m, s, *_ in mocks_table(d) if m in REQUIRED_MOCKS and s != "PASS"]
    print("\nto run now: " + (", ".join(todo) if todo else "nothing (all required mocks current and passing)"))
    return 0


def cmd_record(a):
    d = os.path.abspath(a.problem)
    m = a.mock.upper()
    if m not in MOCKS:
        print(f"unknown mock {m}; one of {', '.join(MOCKS)}")
        return 2
    p = os.path.join(state_dir(d), "mocks.json")
    st = load_json(p, {})
    st[m] = {"inputs": inputs_hash(d, MOCKS[m]), "result": a.result.lower(), "note": a.note or "",
             "date": f"{datetime.datetime.now():%Y-%m-%d %H:%M}"}
    save_json(p, st)
    print(f"recorded {m} {a.result.lower()} for inputs {st[m]['inputs']}")
    return 0


def cmd_mark_uploaded(a):
    d = os.path.abspath(a.problem)
    save_json(os.path.join(state_dir(d), "uploaded.json"),
              {"date": f"{datetime.datetime.now():%Y-%m-%d %H:%M}", "fingerprint": inputs_hash(d, FIELDS),
               "files": {f: sha(os.path.join(d, f)) for f in FIELDS}})
    print(f"marked current bytes as uploaded (fingerprint {inputs_hash(d, FIELDS)})")
    return 0


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = ap.add_subparsers(dest="cmd", required=True)
    r = sub.add_parser("run")
    r.add_argument("problem")
    g = r.add_mutually_exclusive_group()
    g.add_argument("--quick", action="store_true")
    g.add_argument("--full", action="store_true")
    r.add_argument("--flaky", type=int)
    r.add_argument("--no-docker", action="store_true")
    r.add_argument("--rebuild", action="store_true", help="rebuild the image even if Dockerfile and pin are unchanged")
    r.add_argument("--pull", action="store_true", help="also re-pull the base image on rebuilds")
    c = sub.add_parser("candidate")
    c.add_argument("problem")
    c.add_argument("patch")
    c.add_argument("--label")
    m = sub.add_parser("mocks")
    m.add_argument("problem")
    rc = sub.add_parser("record")
    rc.add_argument("problem")
    rc.add_argument("mock")
    rc.add_argument("result", choices=["pass", "fail", "PASS", "FAIL"])
    rc.add_argument("--note")
    mu = sub.add_parser("mark-uploaded")
    mu.add_argument("problem")
    a = ap.parse_args()
    return {"run": cmd_run, "candidate": cmd_candidate, "mocks": cmd_mocks, "record": cmd_record,
            "mark-uploaded": cmd_mark_uploaded}[a.cmd](a)


if __name__ == "__main__":
    sys.exit(main())
