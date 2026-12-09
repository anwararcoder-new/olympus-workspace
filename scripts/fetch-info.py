#!/usr/bin/env python3
"""
fetch-info.py: read everything about one of your Shipd Olympus challenges, without the shipd CLI.

The shipd CLI does not work on the Starter tier. This script reads the same data the CLI reads (same backend
functions, same JSON shapes) through your normal browser session, and writes it in the kit's layout.

READ-ONLY. It only calls backend *queries*, plus one read-only action that returns a download link for a run's
files (artifactProxy:fetchArtifact, the same call `shipd runs download` makes). It cannot save, push, press a check,
buy a run, start Trial QA or submit: those calls are refused in code.

    python3 scripts/fetch-info.py --login                       # once: log in in a browser window, session saved
    python3 scripts/fetch-info.py list [--status accepted]      # your challenges (replaces `shipd problems list`)
    python3 scripts/fetch-info.py --problem-dir workspace/problems/<slug> --url <challenge URL>   # first time
    python3 scripts/fetch-info.py --problem-dir workspace/problems/<slug>                         # later: id is remembered
    python3 scripts/fetch-info.py --url <challenge URL> [--out DIR]   # review any challenge you can open, outside the kit

Options:
    --runs new|current|all|none|<id,id>   which runs to download (default: new = current runs not downloaded yet)
    --wait [--interval S] [--timeout M]   poll (read-only) until no check, build or run is active, then fetch
    --adopt          write the site's content into missing local files of --problem-dir (never overwrites)
    --raw            also keep every raw response under raw/ (for debugging)
    --discover       list the backend functions the page uses (when the site renames something)
    --headful        show the browser window
    --clone / --no-clone   standalone mode only: clone the task repo at the base commit

Output (kit mode: <problem-dir>/site/ ; standalone: ./<Title>/):
    problem-id.txt, problem-url.txt
    pulled/              the site's saved content: task.json, description.md, Dockerfile, test.patch, solution.patch, ...
    problem-view.json, problem-versions.json, checks-view.json, image-status.json, runs-list.json, runs-presets.json
                         same shapes as `shipd ... --json` (scripts/checks_summary.py and runs_summary.py read them)
    report.md            one page: readiness, prechecks, Scope Gate, quality checks, image, Trial QA, runs, sync
    reports/             prechecks.md, quality-checks.md, scope-gate.md, trial-qa.md, runs.md, previous-reviews.md, ...
    agent-runs/<run id>/ trajectory.json, workspace-diff.patch, solution-patch.patch, test-log.txt,
                         junit-baseline.xml, junit-new.xml, eval-result.json, run.json, run.txt
    runs-index.tsv       one row per run (same columns as the approved corpus)
    sync.md              kit mode: local upload files vs what the site has (+ site/local-check/uploaded.json)
    fetch-log.md         every backend call and whether it worked

Needs: python3, `pip install playwright` and `playwright install chromium` (or Chrome/Edge installed).
Node is optional (only used to read the page's embedded state as a fallback).
The session file (.secrets/shipd_auth_state.json) is a login cookie: never share it, never commit it.
"""

import argparse
import base64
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
import urllib.error
import urllib.request
from pathlib import Path

if sys.platform == "win32":
    sys.stdout.reconfigure(encoding="utf-8", errors="replace")
    sys.stderr.reconfigure(encoding="utf-8", errors="replace")

SCRIPT_DIR = Path(__file__).resolve().parent
KIT = SCRIPT_DIR.parent
DEV = os.environ.get("SHIPD_FETCH_DEV") == "1"          # tests only: allows http://127.0.0.1 backends
QUEST_URL = os.environ.get("SHIPD_FETCH_QUEST_URL", "https://shipd.ai/quests/olympus") if DEV else "https://shipd.ai/quests/olympus"
CONFIG_URL = QUEST_URL + "/api/cli/config"              # public: {"convexUrl": ..., "minCliVersion": ...}
CONVEX_URL_DEFAULT = "https://academic-jellyfish-943.convex.cloud"


def auth_file() -> Path:
    env = os.environ.get("SHIPD_AUTH_FILE")
    if env:
        return Path(env).expanduser()
    new = KIT / ".secrets" / "shipd_auth_state.json"
    legacy = KIT / "shipd_auth_state.json"
    return legacy if (not new.exists() and legacy.exists()) else new


# Read-only allowlist. Anything not here is refused before a request is made.
READ_ACTIONS = {"artifactProxy:fetchArtifact"}

# Run files, as `shipd runs download --all-artifacts` names them.
RUN_ARTIFACT_FILES = {
    "trajectory": "trajectory.json",
    "workspaceDiff": "workspace-diff.patch",
    "solutionPatch": "solution-patch.patch",
    "testLog": "test-log.txt",
    "junitBaselineXml": "junit-baseline.xml",
    "junitNewXml": "junit-new.xml",
    "evalResult": "eval-result.json",
}
# Content fields, as `shipd problems pull` names them.
CONTENT_FILES = {
    "description": "description.md",
    "dockerfile": "Dockerfile",
    "testPatch": "test.patch",
    "solutionPatch": "solution.patch",
    "solutionApproach": "approach.md",
    "environmentDescription": "environment.md",
    "hintText": "hint.md",
    "hintJustification": "hint-justification.md",
}
TASK_JSON_FIELDS = ["title", "language", "category", "difficulty", "githubRepoUrl", "githubCommitHash",
                    "githubIssueUrl", "testOutputMode", "estimatedLOC"]
CHECK_NAMES = {
    "verifyTests": "Verify Tests",
    "verifySolution": "Verify Solution",
    "verifyFlakiness": "Flakiness",
    "descriptionQuality": "Task Prompt Quality",
    "solutionQuality": "Solution Quality",
    "rewardHacking": "Reward Hacking",
    "verifyFairness": "Test Quality",
    "taskQuality": "Task Quality (legacy)",
    "rolloutCoach": "Rollout Coach",
    "autoReview": "Auto Review",
    "verifierIncompleteness": "Verifier Completeness Audit",
    "environmentQuality": "Env Quality (legacy)",
}
REQUIRED_CHECKS = ["verifyTests", "verifySolution", "verifyFlakiness", "descriptionQuality", "solutionQuality",
                   "rewardHacking", "verifyFairness"]
INDEX_COLUMNS = ["run", "agent", "status", "verdict", "sequence_length", "compacted", "re_eval_round", "state",
                 "created_utc", "files"]
# Kit upload files <-> site fields
SYNC_FIELDS = [("Title.txt", "title"), ("Category.txt", "category"), ("meta.md", "description"),
               ("test.patch", "testPatch"), ("solution.patch", "solutionPatch"), ("Dockerfile", "dockerfile"),
               ("Base Commit.txt", "githubCommitHash")]

LOG = []  # (call, ok, note)
AUTH = {"failed": False}


def log(call, ok, note=""):
    LOG.append((call, ok, note))
    if not ok:
        print(f"  ! {call}: {note[:160]}")


# ──────────────────────────────────────────────────────────────────────────────
# Page state (SSR) extraction: optional, needs node
# ──────────────────────────────────────────────────────────────────────────────

EXTRACT_JS = r"""
const fs = require('fs'); const vm = require('vm');
const { ReadableStream, WritableStream, TransformStream } = require('stream/web');
process.on('unhandledRejection', () => {});
const html = fs.readFileSync(process.argv[2], 'utf-8');
const scripts = []; const re = /<script[^>]*>([\s\S]*?)<\/script>/gi; let m;
while ((m = re.exec(html)) !== null) { const c = m[1].trim(); if (c) scripts.push(c); }
const sandbox = { self: {}, window: {}, document: { querySelectorAll: () => [] },
  $_TSR: { c() {}, p(e) {}, buffer: [], router: () => {} }, ReadableStream, WritableStream, TransformStream,
  TextEncoder, TextDecoder, URL, URLSearchParams, AbortController,
  Headers: globalThis.Headers || class {}, Request: globalThis.Request || class {}, Response: globalThis.Response || class {},
  console: { log(){}, warn(){}, error(){} }, setTimeout, clearTimeout, Promise, queueMicrotask,
  Uint8Array, ArrayBuffer, DataView, Map, Set, WeakMap, WeakSet, Symbol, Proxy, Reflect, JSON, Math, Date, RegExp,
  Error, TypeError, RangeError, SyntaxError, Number, String, Boolean, Object, Array, parseInt, parseFloat, isNaN,
  isFinite, encodeURIComponent, decodeURIComponent, encodeURI, decodeURI, atob: globalThis.atob, btoa: globalThis.btoa };
sandbox.self.$R = {}; sandbox.$R = sandbox.self.$R; vm.createContext(sandbox);
for (const code of scripts) {
  try { vm.runInContext(code, sandbox, { timeout: 15000 }); }
  catch (e) { try { vm.runInContext(code.replace(/\bimport\s*\([^)]*\)/g, "'__stripped__'"), sandbox, { timeout: 15000 }); } catch (e2) {} }
}
const $R = sandbox.self.$R || sandbox.$R || {};
function clean(o, seen) {
  if (o === null || typeof o !== 'object') return typeof o === 'function' ? undefined : o;
  if (seen.has(o)) return '[circular]'; seen.add(o); let r;
  if (Array.isArray(o)) r = o.map(v => clean(v, seen));
  else { const cn = o.constructor && o.constructor.name; if (cn && !['Object','Array'].includes(cn)) { seen.delete(o); return undefined; }
    r = {}; for (const [k, v] of Object.entries(o)) { if (typeof v === 'function') continue;
      if (v && typeof v === 'object' && v.__SEROVAL_STREAM__) continue; const c = clean(v, seen); if (c !== undefined) r[k] = c; } }
  seen.delete(o); return r;
}
let queries = null;
(function find(o, d) { if (!o || typeof o !== 'object' || d > 6 || queries) return;
  if (o.dehydratedData && o.dehydratedData.dehydratedQueryClient && o.dehydratedData.dehydratedQueryClient.queries) {
    queries = o.dehydratedData.dehydratedQueryClient.queries; return; }
  for (const v of (Array.isArray(o) ? o : Object.values(o))) find(v, d + 1); })($R, 0);
if (!queries) { console.error('no dehydrated query client in the page'); process.exit(2); }
const out = []; for (const q of queries) { try { out.push({ key: clean(q.queryKey, new WeakSet()), data: clean(q.state && q.state.data, new WeakSet()) }); } catch (e) {} }
fs.writeFileSync(process.argv[3], JSON.stringify(out), 'utf-8');
"""


def extract_page_state(html: str) -> dict:
    """{query name: {"args": ..., "data": ...}} from the page's embedded state. Empty dict if unavailable."""
    if not html or "dehydratedData" not in html:
        return {}
    if not shutil.which("node"):
        log("page state", False, "node is not installed; skipping the embedded-state fallback")
        return {}
    with tempfile.TemporaryDirectory() as tmp:
        hp, jp, op = Path(tmp, "p.html"), Path(tmp, "x.js"), Path(tmp, "o.json")
        hp.write_text(html, encoding="utf-8")
        jp.write_text(EXTRACT_JS, encoding="utf-8")
        r = subprocess.run(["node", str(jp), str(hp), str(op)], capture_output=True, text=True, timeout=90,
                           encoding="utf-8", errors="replace")
        if r.returncode != 0 or not op.exists():
            log("page state", False, (r.stderr or "node extraction failed").strip()[:300])
            return {}
        raw = json.loads(op.read_text(encoding="utf-8"))
    state = {}
    for e in raw:
        key = e.get("key")
        if not isinstance(key, list) or not key:
            continue
        if key[0] == "convexQuery" and len(key) > 1:
            name, args = key[1], (key[2] if len(key) > 2 else None)
        else:
            name, args = key[0], (key[1] if len(key) > 1 else None)
        state.setdefault(str(name), {"args": args, "data": e.get("data")})
    log("page state", True, f"{len(state)} queries embedded in the page")
    return state


# ──────────────────────────────────────────────────────────────────────────────
# Browser session: login, page HTML, fresh tokens
# ──────────────────────────────────────────────────────────────────────────────

CLERK_TOKEN_JS = """async () => {
  for (let i = 0; i < 60; i++) {
    const c = window.Clerk;
    if (c && c.session) {
      try { return await c.session.getToken({ template: 'convex' }); } catch (e) { return 'ERR:' + e; }
    }
    if (c && c.loaded && !c.session) return 'ERR:no Clerk session (logged out?)';
    await new Promise(r => setTimeout(r, 500));
  }
  return 'ERR:Clerk did not load';
}"""


def launch_browser(p, headless):
    errors = []
    for label, opts in (("Playwright Chromium", {}), ("Microsoft Edge", {"channel": "msedge"}),
                        ("Google Chrome", {"channel": "chrome"})):
        try:
            return p.chromium.launch(headless=headless, **opts)
        except Exception as exc:  # noqa: BLE001
            errors.append(f"  - {label}: {str(exc).splitlines()[0]}")
    raise RuntimeError("Could not start a browser. Run `playwright install chromium`, or install Chrome/Edge.\n"
                       + "\n".join(errors))


def jwt_exp(token):
    try:
        payload = token.split(".")[1]
        payload += "=" * (-len(payload) % 4)
        return int(json.loads(base64.urlsafe_b64decode(payload)).get("exp", 0))
    except Exception:  # noqa: BLE001
        return 0


class Session:
    """Owns the browser for the whole fetch so the short-lived backend token can be refreshed."""

    def __init__(self, page_url, headless=True, page_html_file=None):
        self.page_url = page_url
        self.headless = headless
        self.html = ""
        self.state = {}
        self._token = None
        self._pw = self._browser = self._ctx = self._page = None
        self.page_html_file = page_html_file

    def __enter__(self):
        if self.page_html_file:  # offline / test mode: no browser
            self.html = Path(self.page_html_file).read_text(encoding="utf-8")
            self.state = extract_page_state(self.html)
            return self
        af = auth_file()
        if not af.exists():
            sys.exit(f"No saved session at {af}.\nRun once: python3 scripts/fetch-info.py --login")
        try:
            from playwright.sync_api import sync_playwright
        except ImportError:
            sys.exit("Playwright is missing: pip install playwright && playwright install chromium")
        self._pw = sync_playwright().start()
        self._browser = launch_browser(self._pw, self.headless)
        self._ctx = self._browser.new_context(storage_state=str(af))
        self._page = self._ctx.new_page()
        resp = self._page.goto(self.page_url, wait_until="commit", timeout=60000)
        try:
            self.html = resp.text() if resp else ""
        except Exception:  # noqa: BLE001
            self.html = ""
        try:
            self._page.wait_for_load_state("load", timeout=45000)
        except Exception:  # noqa: BLE001
            pass
        if not self.html:
            try:
                self.html = self._page.content()
            except Exception:  # noqa: BLE001
                self.html = ""
        self.state = extract_page_state(self.html)
        return self

    def __exit__(self, *exc):
        try:
            if self._ctx is not None:
                self._ctx.storage_state(path=str(auth_file()))  # keep cookies fresh
        except Exception:  # noqa: BLE001
            pass
        for obj in (self._browser,):
            try:
                if obj is not None:
                    obj.close()
            except Exception:  # noqa: BLE001
                pass
        if self._pw is not None:
            self._pw.stop()

    def token(self, force=False):
        if self._token and not force and jwt_exp(self._token) - time.time() > 20:
            return self._token
        tok = None
        if self._page is not None:
            try:
                got = self._page.evaluate(CLERK_TOKEN_JS)
                if isinstance(got, str) and not got.startswith("ERR:") and got.count(".") == 2:
                    tok = got
                elif force or not self._token:
                    log("session token (Clerk)", False, str(got))
            except Exception as exc:  # noqa: BLE001
                log("session token (Clerk)", False, str(exc))
            if not tok and force:  # reload the page: a fresh embedded token
                try:
                    resp = self._page.reload(wait_until="load", timeout=60000)
                    self.html = resp.text() if resp else self._page.content()
                    self.state = extract_page_state(self.html) or self.state
                except Exception as exc:  # noqa: BLE001
                    log("page reload", False, str(exc))
        if not tok:
            emb = (self.state.get("convexToken") or {}).get("data")
            if isinstance(emb, str) and emb.count(".") == 2:
                tok = emb
        if not tok and os.environ.get("SHIPD_FETCH_TOKEN") and DEV:
            tok = os.environ["SHIPD_FETCH_TOKEN"]
        if not tok:
            sys.exit("Could not get a session token: the saved login has probably expired.\n"
                     "Run: python3 scripts/fetch-info.py --login")
        self._token = tok
        return tok


def login(url):
    try:
        from playwright.sync_api import sync_playwright
    except ImportError:
        sys.exit("Playwright is missing: pip install playwright && playwright install chromium")
    af = auth_file()
    print("A browser window opens. Log in to Shipd there, then come back and press ENTER.")
    with sync_playwright() as p:
        browser = launch_browser(p, headless=False)
        ctx = browser.new_context()
        page = ctx.new_page()
        page.goto(url or QUEST_URL)
        input("Press ENTER after you are logged in and see your Olympus page... ")
        af.parent.mkdir(parents=True, exist_ok=True)
        ctx.storage_state(path=str(af))
        try:
            os.chmod(af, 0o600)
        except OSError:
            pass
        got = page.evaluate(CLERK_TOKEN_JS)
        browser.close()
    ok = isinstance(got, str) and not got.startswith("ERR:")
    print(f"Session saved to {af}" + ("" if ok else f"  (warning: could not confirm the login: {got})"))
    gi = KIT / ".gitignore"
    try:
        lines = gi.read_text().splitlines() if gi.exists() else []
        if ".secrets/" not in lines:
            gi.write_text("\n".join(lines + [".secrets/"]) + "\n")
    except OSError:
        pass


# ──────────────────────────────────────────────────────────────────────────────
# Backend (Convex HTTP API), read-only
# ──────────────────────────────────────────────────────────────────────────────

class Backend:
    def __init__(self, session: Session, raw_dir: Path | None):
        self.s = session
        self.raw_dir = raw_dir
        self.base = self._discover_base()

    def _discover_base(self):
        if DEV and os.environ.get("SHIPD_FETCH_CONVEX_URL"):
            return os.environ["SHIPD_FETCH_CONVEX_URL"].rstrip("/")
        try:
            with urllib.request.urlopen(CONFIG_URL, timeout=15) as r:
                url = json.loads(r.read()).get("convexUrl")
            if self._trusted(url):
                log("backend url", True, url)
                return url.rstrip("/")
        except Exception as exc:  # noqa: BLE001
            log("backend url (config endpoint)", False, f"{exc}; using {CONVEX_URL_DEFAULT}")
        return CONVEX_URL_DEFAULT

    @staticmethod
    def _trusted(url):
        if not isinstance(url, str):
            return False
        if DEV and re.match(r"^http://(127\.0\.0\.1|localhost)(:\d+)?(/|$)", url):
            return True
        return bool(re.match(r"^https://[a-z0-9-]+\.convex\.(cloud|site)(/|$)", url))

    def _post(self, kind, path, args, token):
        body = json.dumps({"path": path, "args": args, "format": "json"}).encode()
        req = urllib.request.Request(f"{self.base}/api/{kind}", data=body, headers={
            "Content-Type": "application/json", "Authorization": f"Bearer {token}"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return json.loads(r.read())
        except urllib.error.HTTPError as e:
            text = e.read().decode("utf-8", "replace")
            try:
                data = json.loads(text)
            except ValueError:
                data = {"status": "error", "errorMessage": text[:500]}
            data.setdefault("status", "error")
            data["_http"] = e.code
            return data

    def call(self, path, args, kind="query", quiet=False):
        """Returns (ok, value_or_error)."""
        if kind == "query":
            pass
        elif kind == "action" and path in READ_ACTIONS:
            pass
        else:
            raise RuntimeError(f"refused: {kind} {path} is not a read-only call")
        for attempt in (0, 1):
            try:
                res = self._post(kind, path, args, self.s.token(force=attempt == 1))
            except (urllib.error.URLError, OSError) as exc:
                if not quiet:
                    log(path, False, f"network: {exc}")
                return False, f"network: {exc}"
            if res.get("status") == "success":
                if not quiet:
                    log(path, True)
                if self.raw_dir is not None:
                    self.raw_dir.mkdir(parents=True, exist_ok=True)
                    (self.raw_dir / (path.replace(":", "__").replace("/", "_") + ".json")).write_text(
                        json.dumps(res.get("value"), indent=2, ensure_ascii=False), encoding="utf-8")
                return True, res.get("value")
            msg = str(res.get("errorMessage") or res.get("message") or res)[:600]
            authish = res.get("_http") in (401, 403) or re.search(
                r"unauthenticated|not authenticated|auth(entication|orization)? (error|failed)|token|jwt|identity", msg, re.I)
            if authish and attempt == 0:
                continue
            if authish:
                AUTH["failed"] = True
            if not quiet:
                log(path, False, msg)
            return False, msg
        return False, "unreachable"

    def first(self, label, candidates, page_names=(), optional=False):
        """Try each (path, args) in order, then the same data embedded in the page. Returns value or None.
        optional: a page extra; when the backend does not offer it, note it without counting it as a failure."""
        errors = []
        for path, args in candidates:
            ok, val = self.call(path, args, quiet=True)
            if ok:
                log(f"{label} <- {path}", True)
                return val
            errors.append(f"{path}: {val}")
        for name in page_names:
            if name in self.s.state:
                log(f"{label} <- page state {name}", True)
                return self.s.state[name]["data"]
        if optional:
            log(label, True, "not available (optional): " + " | ".join(errors))
        else:
            log(label, False, " | ".join(errors) or "no source")
        return None


# ──────────────────────────────────────────────────────────────────────────────
# Fetch
# ──────────────────────────────────────────────────────────────────────────────

ID_RE = re.compile(r"(?<![a-z0-9])([a-z0-9]{32})(?![a-z0-9])")


def problem_id_from(url):
    ids = ID_RE.findall(url or "")
    return ids[-1] if ids else None


def get_problem(be: Backend, pid):
    val = be.first("challenge", [("problems:getWithLatestVersion", {"problemId": pid})])
    if isinstance(val, dict) and val.get("latestVersion"):
        return val
    page = (be.s.state.get("problems:getWithVersion") or {}).get("data")  # the page's own shape
    if isinstance(page, dict) and page.get("version"):
        out = dict(page)
        out["latestVersion"] = out.pop("version")
        log("challenge <- page state problems:getWithVersion", True)
        return out
    return None


def fetch_all(be: Backend, pid):
    problem = get_problem(be, pid)
    if not problem and AUTH["failed"]:
        sys.exit("The backend refused the session token: the saved login has expired.\n"
                 "Run: python3 scripts/fetch-info.py --login   (then run this command again)")
    if not problem:
        sys.exit("Could not read the challenge. Check the id/URL, that this account owns it, and that the session "
                 "is valid (--login). See fetch-log.md.")
    v = problem["latestVersion"]
    vid = v["_id"]
    d = {"problem": problem, "version": v}
    q = be.first
    d["stages"] = q("prechecks", [("stages:getValidationResults", {"itemId": pid, "versionId": vid})],
                    ["stages:getValidationResults"])
    d["scopeGate"] = q("scope gate", [("scopeGate:getScopeGate", {"versionId": vid})], ["scopeGate:getScopeGate"])
    d["dynamicChecks"] = q("quality checks", [("runDynamicChecks:getDynamicChecks", {"versionId": vid})],
                           ["runDynamicChecks:getDynamicChecks"])
    d["checkOrder"] = q("check order", [("runDynamicChecks:getCheckOrder", {"versionId": vid})])
    d["trialQa"] = q("trial qa", [("fpReview:getFpCheckForVersion", {"versionId": vid})],
                     ["fpReview:getFpCheckForVersion"])
    d["readiness"] = q("readiness", [("submissionReadiness:getSubmissionReadiness", {"problemId": pid})],
                       ["submissionReadiness:getSubmissionReadiness"])
    d["criteria"] = q("rollout criteria", [("runAgentRuns:getAgentRunCriteria", {"versionId": vid})],
                      ["runAgentRuns:getAgentRunCriteria"])
    d["verification"] = q("submit verification", [("deliveryVerify:getSubmitVerification", {"problemId": pid})])
    d["versions"] = q("versions", [("problems:listVersions", {"problemId": pid})])
    d["runs"] = q("runs", [("runAgentRuns:getAgentRuns", {"versionId": vid})], ["runAgentRuns:getAgentRuns"])
    d["presets"] = q("run presets", [("runAgentRuns:getRunPresets", {"versionId": vid})])
    d["image"] = q("image status", [("dockerImage:getImageStatus", {"versionId": vid})], ["dockerImage:getImageStatus"])
    d["build"] = q("image build", [("dockerImage:getLatestBuildJobForVersion", {"versionId": vid})])
    d["gate"] = q("image gate", [("dockerImage:getImageBuildGate", {"versionId": vid})])
    # extras the page shows (best effort)
    d["comments"] = q("inline comments", [("inlineComments:getForProblem", {"problemId": pid})], optional=True)
    d["reviews"] = q("review history", [("reviews:getReviewHistory", {"problemId": pid})], optional=True)
    d["manager"] = q("manager feedback", [("managerReview:getManagerFeedbackHistory", {"problemId": pid})], optional=True)
    d["orchestrator"] = q("auto review", [("orchestratorReview:getOrchestratorReview", {"versionId": vid})], optional=True)
    if not isinstance(d["runs"], list):
        d["runs"] = []
    return d


def active_count(be: Backend, pid):
    """Same idea as `shipd checks wait`: how many checks, builds and runs are still going."""
    problem = get_problem(be, pid)
    vid = problem["latestVersion"]["_id"]
    n = 0
    ok, dyn = be.call("runDynamicChecks:getDynamicChecks", {"versionId": vid}, quiet=True)
    for k, c in (dyn or {}).items() if ok and isinstance(dyn, dict) else []:
        if isinstance(c, dict) and not k.startswith("_") and c.get("status") in ("pending", "running", "queued"):
            n += 1
    ok, order = be.call("runDynamicChecks:getCheckOrder", {"versionId": vid}, quiet=True)
    if ok and isinstance(order, dict):
        n += len(order.get("waiting") or [])
    ok, tq = be.call("fpReview:getFpCheckForVersion", {"versionId": vid}, quiet=True)
    if ok and isinstance(tq, dict) and tq.get("state") == "running":
        n += 1
    ok, st = be.call("stages:getValidationResults", {"itemId": pid, "versionId": vid}, quiet=True)
    if ok and isinstance(st, dict):
        n += sum(1 for g in st.values() if isinstance(g, dict) and str(g.get("status", "")).lower() == "pending")
    ok, sg = be.call("scopeGate:getScopeGate", {"versionId": vid}, quiet=True)
    if ok and isinstance(sg, dict) and sg.get("inFlight"):
        n += 1
    ok, b = be.call("dockerImage:getLatestBuildJobForVersion", {"versionId": vid}, quiet=True)
    if ok and isinstance(b, dict) and b.get("status") in ("pending", "running"):
        n += 1
    ok, runs = be.call("runAgentRuns:getAgentRuns", {"versionId": vid}, quiet=True)
    if ok and isinstance(runs, list):
        n += sum(1 for r in runs if isinstance(r, dict) and r.get("status") in ("pending", "running", "queued"))
    return n


# ──────────────────────────────────────────────────────────────────────────────
# Writers
# ──────────────────────────────────────────────────────────────────────────────

def wjson(path: Path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(path.suffix + ".part")
    tmp.write_text(json.dumps(obj, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
    os.replace(tmp, path)


def wtext(path: Path, text: str):
    path.parent.mkdir(parents=True, exist_ok=True)
    if text and not text.endswith("\n"):
        text += "\n"
    tmp = path.with_suffix(path.suffix + ".part")
    tmp.write_text(text, encoding="utf-8")
    os.replace(tmp, path)


def ts(ms):
    if not isinstance(ms, (int, float)) or not ms:
        return ""
    return datetime.datetime.fromtimestamp(ms / 1000, datetime.timezone.utc).strftime("%Y-%m-%d %H:%M UTC")


def one_line(s, n=220):
    s = " ".join(str(s or "").split())
    return s if len(s) <= n else s[: n - 1] + "…"


def json_block(obj, min_fence=3):
    text = obj if isinstance(obj, str) else json.dumps(obj, indent=2, ensure_ascii=False)
    fence = "`" * max([min_fence] + [len(m) + 1 for m in re.findall(r"`{3,}", text)])
    return f"{fence}json\n{text}\n{fence}"


def write_site_json(root: Path, d):
    p, v = d["problem"], d["version"]
    wjson(root / "problem-view.json", {**p, "checks": {"stages": d["stages"], "dynamicChecks": d["dynamicChecks"],
                                                       "trialQa": d["trialQa"], "readiness": d["readiness"]},
                                       "rolloutCriteria": d["criteria"], "submitVerification": d["verification"]})
    wjson(root / "problem-versions.json", d["versions"])
    wjson(root / "checks-view.json", {"version": v.get("version"), "prechecks": d["stages"], "scopeGate": d["scopeGate"],
                                      "dynamicChecks": d["dynamicChecks"], "trialQa": d["trialQa"],
                                      "readiness": d["readiness"]})
    wjson(root / "image-status.json", {"version": v.get("version"), "image": d["image"], "build": d["build"],
                                       "gate": d["gate"]})
    wjson(root / "runs-list.json", d["runs"])
    wjson(root / "runs-presets.json", d["presets"])
    wjson(root / "check-order.json", d["checkOrder"])
    for key, name in (("comments", "inline-comments"), ("reviews", "review-history"), ("manager", "manager-feedback"),
                      ("orchestrator", "auto-review")):
        if d.get(key):
            wjson(root / "extras" / f"{name}.json", d[key])


def site_content(d):
    p, v = d["problem"], d["version"]
    task = {}
    src = {**p, **v}
    if isinstance(p.get("title"), str):
        task["title"] = p["title"]
    for f in TASK_JSON_FIELDS[1:]:
        val = src.get(f)
        if f == "estimatedLOC":
            if isinstance(val, (int, float)):
                task[f] = val
        elif isinstance(val, str) and val:
            task[f] = val
    files = {k: v[k] for k in CONTENT_FILES if isinstance(v.get(k), str) and v.get(k)}
    return task, files


def write_pulled(root: Path, d):
    task, files = site_content(d)
    pulled = root / "pulled"
    if pulled.exists():
        shutil.rmtree(pulled)  # our own folder: always exactly what the site has now
    pulled.mkdir(parents=True)
    (pulled / "task.json").write_text(json.dumps(task, indent=2) + "\n", encoding="utf-8")
    for field, name in CONTENT_FILES.items():
        if field in files:
            (pulled / name).write_bytes(files[field].encode("utf-8"))  # byte for byte, no newline added
    return task, files


def quick_setup(d):
    p, v = d["problem"], d["version"]
    repo, pid = v.get("githubRepoUrl", ""), p.get("_id", "")
    folder = (repo.rstrip("/").split("/")[-1].replace(".git", "") or "repo") + f"-{pid}"
    out = ["cat <<'EOSCRIPT' | bash", "#!/bin/bash", "", "# Clone repository and checkout commit",
           f"git clone {repo} {folder} --recurse-submodules", f"cd {folder}", f"git checkout {v.get('githubCommitHash', '')}",
           "", "# Create challenge branch", f"git checkout -b shipd-challenge/{pid}-v{v.get('version')}"]
    if v.get("description"):
        out += ["", "# Write problem description (reference only)", "cat > problem.md << '__SHIPD_PROBLEM_CONTENT__'",
                v["description"], "__SHIPD_PROBLEM_CONTENT__"]
    if v.get("testPatch"):
        out += ["", "# Create and apply test patch", "cat > test.patch << '__SHIPD_PATCH_CONTENT__'", v["testPatch"],
                "__SHIPD_PATCH_CONTENT__", "git apply test.patch"]
    if v.get("dockerfile"):
        out += ["", "# Create Dockerfile", "cat > Dockerfile << '__SHIPD_DOCKERFILE_CONTENT__'", v["dockerfile"],
                "__SHIPD_DOCKERFILE_CONTENT__"]
    if v.get("solutionPatch"):
        out += ["", "# Write solution patch (reference only, not applied)", "cat > solution.patch << '__SHIPD_SOLUTION_CONTENT__'",
                v["solutionPatch"], "__SHIPD_SOLUTION_CONTENT__"]
    out += ["", "EOSCRIPT", "", f"cd {folder}", "", "# docker build -t olympus-challenge .",
            "# docker run -it --network=none olympus-challenge"]
    return "\n".join(out)


# ── runs ──

def run_state(r):
    return "stale" if r.get("stale") else "current"


def select_runs(runs, mode, runs_dir: Path):
    ended = [r for r in runs if isinstance(r, dict) and r.get("status") in ("completed", "failed") and r.get("jobId")
             and not r.get("scratched")]
    if mode == "none":
        return []
    if mode == "all":
        return ended
    if mode in ("new", "current"):
        pick = [r for r in ended if not r.get("stale")]
        if mode == "new":
            pick = [r for r in pick if not (runs_dir / r["id"]).is_dir()]
        return pick
    ids = {x.strip() for x in mode.split(",") if x.strip()}
    return [r for r in runs if isinstance(r, dict) and (r.get("id") in ids or r.get("jobId") in ids)]


def artifact_url(be: Backend, run, key, vid):
    ok, url = be.call("artifactProxy:getArtifactUrl", {"artifactKey": key, "jobId": run["jobId"]}, quiet=True)
    if ok and isinstance(url, dict):
        url = url.get("url")
    if not (ok and url):
        ok, url = be.call("artifactProxy:fetchArtifact", {"jobId": run["jobId"], "artifactKey": key, "versionId": vid},
                          kind="action", quiet=True)
        if ok and isinstance(url, dict):
            url = url.get("url")
    if ok and isinstance(url, str) and be._trusted(url):
        return url, None
    return None, (url if isinstance(url, str) else "not available")


def run_txt(r):
    o = r.get("output") or {}
    return "\n".join([
        f"Run ID: {r.get('id')}",
        f"Solver: {r.get('taskAgentCodename') or ''}",
        f"Run: {r.get('label') or ''}",
        f"Verdict: {r.get('verdict') or o.get('verdict') or ''}",
        f"Status: {r.get('status') or ''}",
        f"State: {run_state(r)}",
        f"Sequence length: {o.get('sequenceLength', '')}",
        f"Compacted: {'yes' if o.get('compacted') else 'no'}",
        f"Re-eval round: {r.get('reEvalRound') or ''}",
        f"Created: {ts(r.get('createdAt'))}",
        f"Summary: {one_line(o.get('summary'), 2000)}",
    ]) + "\n"


def download_runs(be: Backend, d, root: Path, mode):
    runs_dir = root / "agent-runs"
    runs_dir.mkdir(parents=True, exist_ok=True)
    vid = d["version"]["_id"]
    chosen = select_runs(d["runs"], mode, runs_dir)
    got = 0
    for r in sorted(chosen, key=lambda x: (x.get("createdAt") or 0, x.get("id"))):
        rid = r["id"]
        if not re.fullmatch(r"[A-Za-z0-9_-]+", rid):
            log(f"run {rid}", False, "unsafe id, skipped")
            continue
        incoming = runs_dir / ".incoming" / rid
        if incoming.exists():
            shutil.rmtree(incoming)
        incoming.mkdir(parents=True)
        saved, missing = 0, []
        for key, name in RUN_ARTIFACT_FILES.items():
            url, why = artifact_url(be, r, key, vid)
            if not url:
                missing.append(f"{key} ({one_line(why, 80)})")
                continue
            try:
                with urllib.request.urlopen(url, timeout=300) as resp:
                    (incoming / name).write_bytes(resp.read())
                saved += 1
            except Exception as exc:  # noqa: BLE001
                missing.append(f"{key} (download failed: {exc})")
        (incoming / "run.json").write_text(json.dumps(r, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
        (incoming / "run.txt").write_text(run_txt(r), encoding="utf-8")
        final = runs_dir / rid
        if saved:
            if final.exists():
                shutil.rmtree(final)
            os.replace(incoming, final)
            got += 1
            log(f"run {r.get('label') or rid}", True, f"{saved} files" + (f"; missing {', '.join(missing)}" if missing else ""))
        else:
            shutil.rmtree(incoming)
            log(f"run {r.get('label') or rid}", False, "no files offered: " + "; ".join(missing)[:300])
    shutil.rmtree(runs_dir / ".incoming", ignore_errors=True)
    # keep run.json / run.txt fresh for runs downloaded earlier (stale flag changes over time)
    by_id = {r.get("id"): r for r in d["runs"] if isinstance(r, dict)}
    for folder in runs_dir.iterdir():
        if folder.is_dir() and folder.name in by_id:
            (folder / "run.json").write_text(json.dumps(by_id[folder.name], indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
            (folder / "run.txt").write_text(run_txt(by_id[folder.name]), encoding="utf-8")
    return got, len(chosen)


def write_runs_index(root: Path, runs):
    rows = []
    for r in sorted([x for x in runs if isinstance(x, dict)], key=lambda x: (x.get("createdAt") or 0, x.get("id"))):
        o = r.get("output") or {}
        folder = root / "agent-runs" / str(r.get("id"))
        rows.append([r.get("id"), r.get("taskAgentCodename") or "", r.get("status") or "", r.get("verdict") or "",
                     o.get("sequenceLength") if o.get("sequenceLength") is not None else "",
                     "compacted" if o.get("compacted") else "", r.get("reEvalRound") or "", run_state(r),
                     ts(r.get("createdAt")).replace(" UTC", ""),
                     len([f for f in folder.iterdir() if f.name not in ("run.json", "run.txt")]) if folder.is_dir() else 0])
    wtext(root / "runs-index.tsv", "\n".join("\t".join(str(c) for c in row) for row in [INDEX_COLUMNS] + rows))


# ── reports ──

def report_items(ar):
    out = []
    if not isinstance(ar, dict):
        return out
    for sev in ("blocking", "notBlocking"):
        for it in ar.get(sev) or []:
            if not isinstance(it, dict):
                out.append((sev, str(it)))
                continue
            text = it.get("text")
            text = " ".join(text) if isinstance(text, list) else str(text or "")
            tags = "/".join(str(it[k]) for k in ("category", "severity", "confidence") if it.get(k))
            lines = [f"- **{'BLOCKING' if sev == 'blocking' else 'non-blocking'}**" + (f" [{tags}]" if tags else "") + f": {text}"]
            for f in it.get("fields") or []:
                if isinstance(f, dict):
                    lines.append(f"  - {f.get('label')}: {f.get('value')}")
            if it.get("where"):
                lines.append(f"  - where: {it['where']}")
            out.append((sev, "\n".join(lines)))
    return out


def check_status(c):
    if not isinstance(c, dict):
        return "not run"
    out = c.get("output") or {}
    verdict = out.get("verdict") if isinstance(out, dict) else None
    s = str(verdict or c.get("status") or "?")
    return s + (" (STALE)" if c.get("stale") else "")


def md_quality(d):
    dyn = d.get("dynamicChecks") or {}
    lines = ["# Quality checks", ""]
    overrides = {k: v for k, v in dyn.items() if k.startswith("_") and v not in (None, False)}
    if overrides:
        lines += ["Overrides: " + ", ".join(f"{k}={v}" for k, v in overrides.items()), ""]
    order = REQUIRED_CHECKS + [k for k in dyn if k not in REQUIRED_CHECKS and not k.startswith("_")]
    for k in order:
        c = dyn.get(k)
        if k not in REQUIRED_CHECKS and not isinstance(c, dict):
            continue
        lines += [f"## {CHECK_NAMES.get(k, k)} (`{k}`): {check_status(c)}", ""]
        if not isinstance(c, dict):
            lines += ["Not run yet.", ""]
            continue
        out = c.get("output") or {}
        meta = [f"status {c.get('status')}", f"finished {ts(c.get('completedAt'))}" if c.get("completedAt") else ""]
        lines += [" · ".join(m for m in meta if m), ""]
        if not isinstance(out, dict):
            lines += [json_block(out), ""]
            continue
        for key in ("summary", "message"):
            if out.get(key):
                lines += [str(out[key]).strip(), ""]
        flags = [f"{key}={out[key]}" for key in ("baselinePassed", "newTestsPassed", "offlineUidPassed",
                                                 "harborOraclePassed", "stable") if key in out]
        if flags:
            lines += ["Flags: " + ", ".join(flags), ""]
        for key in ("withSolutionFlakyTests", "failToPassTests", "passToPassTests"):
            if out.get(key):
                lines += [f"{key}: " + one_line(json.dumps(out[key]), 1500), ""]
        for key in ("newTestResults", "baselineTestResults"):
            res = out.get(key)
            if isinstance(res, list):
                bad = [x for x in res if isinstance(x, dict) and str(x.get("status", x.get("outcome", ""))).lower()
                       not in ("pass", "passed", "success", "ok")]
                lines += [f"{key}: {len(res)} results, {len(bad)} not passing" +
                          (": " + ", ".join(one_line(x.get("name") or x.get("test") or x, 120) for x in bad[:20]) if bad else ""), ""]
        ev = out.get("evaluation")
        if isinstance(ev, dict):
            vb = ev.get("verdictBasis") or {}
            lines += [f"requirementCount: {json.dumps(ev.get('requirementCount'))} · majors {vb.get('majors')} · "
                      f"minors {vb.get('minors')}", ""]
            for cm in ev.get("comments") or []:
                lines.append("- " + (cm if isinstance(cm, str) else one_line(json.dumps(cm, ensure_ascii=False), 1500)))
            if ev.get("comments"):
                lines.append("")
        items = report_items(out.get("authorReport"))
        if items:
            lines += [x for _, x in items] + [""]
        known = {"summary", "message", "verdict", "completed", "executionTimeSeconds", "authorReport", "evaluation",
                 "baselinePassed", "newTestsPassed", "offlineUidPassed", "harborOraclePassed", "stable",
                 "withSolutionFlakyTests", "failToPassTests", "passToPassTests", "newTestResults", "baselineTestResults"}
        extra = {key: val for key, val in out.items() if key not in known}
        if extra:
            lines += ["<details><summary>other fields</summary>", "", json_block(extra), "", "</details>", ""]
    return "\n".join(lines)


def md_prechecks(d):
    st = d.get("stages") or {}
    lines = ["# Prechecks", ""]
    if not isinstance(st, dict) or not st:
        return "# Prechecks\n\nNot run yet.\n"
    for gid, g in st.items():
        if not isinstance(g, dict):
            continue
        lines += [f"## {g.get('name', gid)}: {g.get('status')}{' (STALE)' if g.get('stale') else ''}", ""]
        for c in g.get("checks") or []:
            s = str(c.get("status", "")).upper()
            lines.append(f"- **{s}** `{c.get('id')}`: {c.get('description') or ''}")
            if s != "PASS" or c.get("id") in ("sequence_length_prediction", "llm_dedup", "plagiarism"):
                if c.get("message"):
                    lines.append(f"  - {c['message']}")
                if c.get("details") and s != "PASS":
                    lines += ["", json_block(c["details"]), ""]
        lines.append("")
    return "\n".join(lines)


def md_scope_gate(d):
    sg = d.get("scopeGate")
    if not isinstance(sg, dict):
        return "# Scope Gate\n\nNot run yet.\n"
    run = sg.get("verdictRun") if isinstance(sg.get("verdictRun"), dict) else sg.get("current") or {}
    out = (run or {}).get("output") or {}
    lines = ["# Scope Gate", "", f"- Verdict: **{str(out.get('verdict') or sg.get('latestVerdict') or '?').upper()}**"
             + (f" · {out['confidence']} confidence" if out.get("confidence") else ""),
             f"- Fresh: {sg.get('fresh')} · fresh pass: {sg.get('freshPass')} · in flight: {sg.get('inFlight')} · "
             f"quality checks may run: {sg.get('canRunDynamicChecks')}"]
    if sg.get("staleReason"):
        lines.append(f"- Stale because: {sg['staleReason']}")
    if run.get("completedAt"):
        lines.append(f"- Completed: {ts(run['completedAt'])}")
    lines.append("")
    for key, title in (("summary", None), ("reasoning", "## Reasoning")):
        if out.get(key):
            lines += ([title, ""] if title else []) + [str(out[key]).strip(), ""]
    finds = [f for f in out.get("findings") or [] if isinstance(f, dict)]
    if finds:
        lines += [f"## Findings ({len(finds)})", ""]
        for f in finds:
            lines.append(f"- **{f.get('category', 'finding')}** ({f.get('severity', '')}): {f.get('claim') or f.get('description') or ''}")
            ev = f.get("evidence")
            if isinstance(ev, dict) and (ev.get("quote") or ev.get("repoPath")):
                lines.append(f"  - evidence: {ev.get('repoPath') or ''} {one_line(ev.get('quote'), 400)}")
        lines.append("")
    log_ = [e for e in out.get("executionLog") or [] if isinstance(e, dict)]
    if log_:
        lines += [f"## Investigation log ({len(log_)} commands)", ""]
        for e in sorted(log_, key=lambda x: x.get("seq", 0)):
            lines.append(f"- `{one_line(e.get('command'), 300)}` → {one_line(e.get('outputSummary'), 300)}")
        lines.append("")
    hist = [h for h in sg.get("history") or [] if isinstance(h, dict)]
    if hist:
        lines += ["## Run history", "", "| # | Verdict | Status | Completed | Refunded |", "|---|---|---|---|---|"]
        for i, h in enumerate(sorted(hist, key=lambda x: x.get("createdAt") or 0), 1):
            lines.append(f"| {i} | {h.get('verdict', '-')} | {h.get('status', '-')} | {ts(h.get('completedAt'))} | {h.get('refunded')} |")
    return "\n".join(lines)


def md_trial_qa(d):
    t = d.get("trialQa")
    if not isinstance(t, dict):
        return "# Trial QA\n\nNot run yet.\n"
    lines = ["# Trial QA", "",
             f"- State: **{t.get('state')}** · passed: {t.get('passed')} · can run: {t.get('canRun')}",
             f"- Runs: included {t.get('includedRuns')} · minimum working {t.get('minWorkingRuns')} · working "
             f"{t.get('workingRunCount')} · priced {t.get('pricedRuns')} · runs changed since check: {t.get('runsChangedSinceCheck')}",
             f"- Cost: base {t.get('baseCost')} · charged {t.get('tokenCost')} · refunded {t.get('refunded')}",
             f"- Requested {ts(t.get('requestedAt'))} · completed {ts(t.get('completedAt'))}", ""]
    for w in ("runRuleWaitsOn", "submitRuleWaitsOn"):
        if t.get(w):
            lines.append(f"- {w}: {one_line(json.dumps(t[w]), 400)}")
    if t.get("reviewPlan"):
        lines += ["", "Review plan: " + ", ".join(f"{p.get('codename')} {p.get('reviewed')}/{p.get('runs')}"
                                                for p in t["reviewPlan"] if isinstance(p, dict)), ""]
    rs = t.get("resultSummary")
    if isinstance(rs, dict):
        if rs.get("summary"):
            lines += [rs["summary"], ""]
        lines += [x for _, x in report_items(rs.get("authorReport"))]
    elif isinstance(rs, list):  # older per-run panel format
        for r in rs:
            if isinstance(r, dict):
                lines.append(f"- run `{r.get('runId')}` {r.get('taskAgentCodename', '')}: {r.get('finalSignal')} "
                             f"({r.get('finalConfidence', '')})")
    return "\n".join(lines)


def md_reviews(d):
    items = [(r.get("submittedAt") or 0, "review", r) for r in d.get("reviews") or [] if isinstance(r, dict)]
    items += [(m.get("createdAt") or 0, "manager", m) for m in d.get("manager") or [] if isinstance(m, dict)]
    if not items:
        return None
    out = ["# Previous reviews", ""]
    for _, kind, r in sorted(items, key=lambda x: x[0]):
        if kind == "review":
            vn = r.get("versionNumber")
            out += [f"## v{vn} · {r.get('reviewerName') or 'reviewer'} · {r.get('outcome')} · {ts(r.get('submittedAt'))}", ""]
            for key, b in (r.get("fieldBands") or {}).items():
                if isinstance(b, dict):
                    out += [f"- {key}: {b.get('band')}/3 ({b.get('confidence', '')}) {one_line(b.get('reasoning'), 2000)}"]
            for key in ("feedback", "otherNotes", "reasoning"):
                if r.get(key):
                    out += ["", str(r[key]).strip()]
        else:
            out += [f"## Manager · {r.get('managerName') or ''} · {r.get('verdict') or ''} · {ts(r.get('createdAt'))}", "",
                    str(r.get("comment") or "").strip()]
        out.append("")
    return "\n".join(out)


def runs_digest(runs):
    cur = [r for r in runs if isinstance(r, dict) and not r.get("stale") and r.get("status") == "completed"
           and not r.get("scratched")]
    by = {}
    for r in cur:
        by.setdefault(r.get("taskAgentCodename") or "?", []).append(r)
    lines = []
    for agent, rs in sorted(by.items()):
        seq = [(r.get("output") or {}).get("sequenceLength") for r in rs]
        seq = [s for s in seq if isinstance(s, (int, float))]
        solves = [r for r in rs if str(r.get("verdict") or "").startswith("PASS")]
        sseq = sorted((r.get("output") or {}).get("sequenceLength") or 0 for r in solves)
        comp = sum(1 for r in rs if (r.get("output") or {}).get("compacted"))
        lines.append(f"- **{agent}**: {len(rs)} current runs, {len(solves)} solved"
                     + (f" (solve lengths {', '.join(f'{s/1000:.0f}K' for s in sseq)})" if solves else "")
                     + (f", lengths {min(seq)/1000:.0f}K–{max(seq)/1000:.0f}K" if seq else "") + f", {comp} compacted")
    return lines


def md_runs(runs):
    rows = sorted([r for r in runs if isinstance(r, dict)], key=lambda x: (x.get("createdAt") or 0, x.get("id")))
    lines = ["# Runs on the latest version", "", *runs_digest(rows), "",
             "| Run | Label | Verdict | Status | State | Seq | Compacted | Created | Summary |",
             "|---|---|---|---|---|---|---|---|---|"]
    for r in rows:
        o = r.get("output") or {}
        flags = ",".join(x for x in ("scratched", "hinted", "legacy") if r.get(x))
        lines.append(f"| `{r.get('id')}` | {r.get('label', '')} | {r.get('verdict') or ''} | {r.get('status')}"
                     f"{' ' + flags if flags else ''} | {run_state(r)} | {o.get('sequenceLength', '')} | "
                     f"{'yes' if o.get('compacted') else ''} | {ts(r.get('createdAt'))} | "
                     f"{one_line(o.get('summary') or r.get('error') or '', 300).replace('|', '/')} |")
    return "\n".join(lines)


def md_report(d, sync_lines):
    p, v = d["problem"], d["version"]
    rd = d.get("readiness") or {}
    lines = [f"# {p.get('title', 'Untitled')}", "",
             f"`{p.get('_id')}` · v{v.get('version')}{' (locked)' if v.get('isLocked') else ' (draft)'} · status "
             f"**{p.get('status')}** · {v.get('category') or p.get('category')} · {v.get('language') or p.get('language')} · "
             f"{v.get('difficulty') or p.get('difficulty') or ''}",
             f"{v.get('githubRepoUrl')} @ `{v.get('githubCommitHash')}`",
             f"Fetched {datetime.datetime.now(datetime.timezone.utc):%Y-%m-%d %H:%M UTC}", ""]
    lines += ["## Readiness", "", f"canSubmit: **{rd.get('canSubmit')}**"
              + (f" · cooldown: {rd.get('cooldownAppliesToProblem')}" if 'cooldownAppliesToProblem' in rd else ""), "",
              "| Row | Status | Detail |", "|---|---|---|"]
    for c in rd.get("criteria") or []:
        if isinstance(c, dict):
            g = f" — {one_line(c.get('guidance'), 200)}" if c.get("guidance") else ""
            lines.append(f"| {c.get('label', c.get('id'))} | {c.get('status')}{' (stale)' if c.get('stale') else ''} | "
                         f"{one_line(c.get('detail'), 200).replace('|', '/')}{g.replace('|', '/')} |")
    lines.append("")
    st = d.get("stages") or {}
    lines += ["## Prechecks", ""]
    for gid, g in (st.items() if isinstance(st, dict) else []):
        if isinstance(g, dict):
            bad = [c for c in g.get("checks") or [] if str(c.get("status", "")).upper() != "PASS"]
            lines.append(f"- {g.get('name', gid)}: **{g.get('status')}**{' (stale)' if g.get('stale') else ''}"
                         + ("" if not bad else " — " + "; ".join(f"{c.get('id')} {c.get('status')}: {one_line(c.get('message'), 160)}" for c in bad)))
            for c in g.get("checks") or []:
                if c.get("id") == "sequence_length_prediction":
                    lines.append(f"  - Predicted Orion run length: {c.get('status')} — {one_line(c.get('message'), 300)}")
    lines.append("")
    sg = d.get("scopeGate") or {}
    if isinstance(sg, dict) and sg:
        out = ((sg.get("verdictRun") or sg.get("current") or {}).get("output") or {})
        lines += ["## Scope Gate", "", f"**{str(sg.get('latestVerdict') or out.get('verdict') or '?').upper()}** · fresh "
                  f"{sg.get('fresh')} — {one_line(out.get('summary'), 400)} (reports/scope-gate.md)", ""]
    dyn = d.get("dynamicChecks") or {}
    lines += ["## Quality checks (details: reports/quality-checks.md)", "", "| Check | Result | Blocking | Notes | Summary |",
              "|---|---|---|---|---|"]
    for k in REQUIRED_CHECKS + [k for k in dyn if k not in REQUIRED_CHECKS and not k.startswith("_")]:
        c = dyn.get(k)
        if k not in REQUIRED_CHECKS and not isinstance(c, dict):
            continue
        out = (c or {}).get("output") or {}
        out = out if isinstance(out, dict) else {}
        ar = out.get("authorReport")
        nb = len((ar or {}).get("blocking") or []) if isinstance(ar, dict) else ""
        nn = len((ar or {}).get("notBlocking") or []) if isinstance(ar, dict) else ""
        summ = (out.get("summary") or out.get("message") or "") if isinstance(out, dict) else ""
        lines.append(f"| {CHECK_NAMES.get(k, k)} | {check_status(c)} | {nb} | {nn} | {one_line(summ, 160).replace('|', '/')} |")
    lines.append("")
    im, b = d.get("image") or {}, d.get("build") or {}
    if im or b:
        lines += ["## Image", "", f"has image {im.get('hasImage')} · stale {im.get('stale')} · build {b.get('status')} · "
                  f"harbor {im.get('harborStatus')} · rebuildSafeNeeded {im.get('rebuildSafeNeeded')} · "
                  f"lastBuildFailedForCurrentInputs {im.get('lastBuildFailedForCurrentInputs')}"
                  + (f" · harbor failure: {one_line(im.get('harborFailureReason'), 200)}" if im.get("harborFailureReason") else ""), ""]
    t = d.get("trialQa")
    if isinstance(t, dict):
        rs = t.get("resultSummary") if isinstance(t.get("resultSummary"), dict) else {}
        lines += ["## Trial QA (reports/trial-qa.md)", "", f"state **{t.get('state')}** · passed {t.get('passed')} · "
                  f"can run {t.get('canRun')} · runs changed since check {t.get('runsChangedSinceCheck')} — "
                  f"{one_line(rs.get('summary'), 200)}", ""]
    cr = d.get("criteria") or {}
    if isinstance(cr, dict) and cr.get("criteria"):
        lines += ["## Rollout criteria", "", f"observed pass rate {cr.get('observedPassRate')} · all passing {cr.get('allPassing')}"]
        for c in cr["criteria"]:
            if isinstance(c, dict):
                lines.append(f"- {c.get('label', c.get('id'))}: {c.get('status')} — {one_line(c.get('detail'), 200)}"
                             + (f" (target: {one_line(c.get('description'), 160)})" if c.get("description") else ""))
        lines.append("")
    lines += ["## Runs (reports/runs.md)", "", *(runs_digest(d.get("runs") or []) or ["No completed current runs."]),
              "", "Roads and the length bar: `python3 -I scripts/runs_summary.py <this folder>`", ""]
    sv = d.get("verification")
    if isinstance(sv, dict) and sv.get("status"):
        lines += ["## Submit", "", f"{sv.get('status')} · {one_line(sv.get('failureSummary'), 300)}", ""]
    if sync_lines:
        lines += ["## Local files vs the site (sync.md)", "", *sync_lines, ""]
    bad = [(c, n) for c, ok, n in LOG if not ok]
    if bad:
        lines += ["## Fetch problems (fetch-log.md)", "", *[f"- {c}: {one_line(n, 200)}" for c, n in bad], ""]
    return "\n".join(lines)


def write_reports(root: Path, d, sync_lines):
    rep = root / "reports"
    wtext(rep / "prechecks.md", md_prechecks(d))
    wtext(rep / "quality-checks.md", md_quality(d))
    wtext(rep / "scope-gate.md", md_scope_gate(d))
    wtext(rep / "trial-qa.md", md_trial_qa(d))
    wtext(rep / "runs.md", md_runs(d.get("runs") or []))
    prev = md_reviews(d)
    if prev:
        wtext(rep / "previous-reviews.md", prev)
    comments = [c for c in d.get("comments") or [] if isinstance(c, dict) and not c.get("resolved")]
    if comments:
        wtext(rep / "bot-comments.md", "# Open inline comments\n\n" + "\n\n".join(
            f"> {one_line(c.get('anchorContent'), 400)}\n\n{str(c.get('body') or '').strip()}" for c in comments))
    vi = (d.get("dynamicChecks") or {}).get("verifierIncompleteness")
    if isinstance(vi, dict) and isinstance(vi.get("output"), dict):
        wtext(rep / "verifier-audit.md", "# Verifier Completeness Audit\n\n" + json_block(vi["output"]))
    wtext(root / "quick-setup.sh", quick_setup(d))
    wtext(root / "report.md", md_report(d, sync_lines))


# ── sync with the kit's local upload files ──

def norm(s):
    return s.replace("\r\n", "\n").rstrip()


def sync_local(pdir: Path, root: Path, d, adopt):
    task, files = site_content(d)
    site_vals = {"title": task.get("title", ""), "category": task.get("category", ""),
                 "githubCommitHash": task.get("githubCommitHash", ""), **files}
    rows, uploaded, lines = [], {}, []
    for local, field in SYNC_FIELDS:
        lp = pdir / local
        sv = site_vals.get(field)
        if sv is None or sv == "":
            rows.append((local, "site has none", ""))
            uploaded[local] = "missing"
            continue
        if not lp.exists():
            if adopt:
                lp.write_bytes(sv.encode("utf-8") + (b"\n" if local.endswith(".txt") else b""))
                rows.append((local, "ADOPTED from the site", ""))
                uploaded[local] = hashlib.sha256(lp.read_bytes()).hexdigest()
            else:
                rows.append((local, "missing locally", "(use --adopt to write it from the site)"))
                uploaded[local] = hashlib.sha256(sv.encode("utf-8")).hexdigest()
            continue
        lb = lp.read_bytes()
        lt = lb.decode("utf-8", "replace")
        if lt == sv:
            rows.append((local, "identical", ""))
            uploaded[local] = hashlib.sha256(lb).hexdigest()
        elif norm(lt) == norm(sv):
            rows.append((local, "same text", "(only line endings / trailing newline differ)"))
            uploaded[local] = hashlib.sha256(lb).hexdigest()
        else:
            a, b = norm(lt).split("\n"), norm(sv).split("\n")
            i = next((k for k in range(min(len(a), len(b))) if a[k] != b[k]), min(len(a), len(b)))
            rows.append((local, "DIFFERENT", f"local {len(lb)} bytes vs site {len(sv.encode())} bytes; first difference at line {i + 1}"))
            uploaded[local] = hashlib.sha256(sv.encode("utf-8")).hexdigest()
    if adopt and not (pdir / "Repo.txt").exists() and task.get("githubRepoUrl"):
        (pdir / "Repo.txt").write_text(task["githubRepoUrl"] + "\n", encoding="utf-8")
    v = d["version"]
    md = ["# Local upload files vs the site", "", f"Site: v{v.get('version')}{' (locked)' if v.get('isLocked') else ' (draft)'}",
          "", "| Local file | Compared with the site | Note |", "|---|---|---|"]
    md += [f"| {a} | {b} | {c} |" for a, b, c in rows]
    diff = [a for a, b, _ in rows if b == "DIFFERENT"]
    md += ["", ("Everything matches: the site has your local bytes." if not diff else
                "Different on the site: " + ", ".join(diff) + ". The site's version is in pulled/. "
                "Uploading the local files stales what reference/platform.md section 2 says.")]
    wtext(root / "sync.md", "\n".join(md))
    lc = root / "local-check"
    lc.mkdir(parents=True, exist_ok=True)
    fp = hashlib.sha256("".join(f"{k}:{uploaded[k]}\n" for k in sorted(uploaded)).encode()).hexdigest()[:16]
    wjson(lc / "uploaded.json", {"date": datetime.datetime.now().strftime("%Y-%m-%d %H:%M"), "source": "fetch-info",
                                 "site_version": v.get("version"), "fingerprint": fp, "files": uploaded})
    lines = [f"- {a}: {b} {c}".rstrip() for a, b, c in rows]
    return lines


# ──────────────────────────────────────────────────────────────────────────────
# Commands
# ──────────────────────────────────────────────────────────────────────────────

def write_log(root: Path):
    md = ["# Fetch log", "", "| Call | OK | Note |", "|---|---|---|"]
    md += [f"| {c} | {'yes' if ok else 'NO'} | {one_line(n, 300).replace('|', '/')} |" for c, ok, n in LOG]
    if any(not ok and re.search(r"could not find public function|not found", n, re.I) for _, ok, n in LOG):
        md += ["", "A backend function was not found: the site may have renamed it. Run "
               "`python3 scripts/fetch-info.py --discover --url <challenge URL>` and update the names in fetch_all()."]
    wtext(root / "fetch-log.md", "\n".join(md))


def resolve_target(a):
    pdir = None
    if a.problem_dir:
        pdir = Path(a.problem_dir).expanduser().resolve()
        if not pdir.is_dir():
            sys.exit(f"--problem-dir {pdir} does not exist")
    pid = a.id or problem_id_from(a.url or "")
    url = a.url
    if pdir is not None:
        site = pdir / "site"
        if not pid and (site / "problem-id.txt").exists():
            pid = (site / "problem-id.txt").read_text().strip()
        if not url and (site / "problem-url.txt").exists():
            url = (site / "problem-url.txt").read_text().strip()
    return pdir, pid, url


def cmd_fetch(a):
    pdir, pid, url = resolve_target(a)
    page_url = url or QUEST_URL
    with Session(page_url, headless=not a.headful, page_html_file=a.page_html) as s:
        if not pid:
            pg = (s.state.get("problems:getWithVersion") or {}).get("data") or {}
            pid = pg.get("_id") if isinstance(pg, dict) else None
        if not pid:
            sys.exit("No challenge id: pass --url <challenge URL> or --id <id> (the 32-character id in the page URL).")
        if pdir is not None:
            root = pdir / "site"
        elif a.out:
            root = Path(a.out).expanduser().resolve()
        else:
            root = None  # named after the title below
        be = Backend(s, None)
        if a.wait:
            t0 = time.time()
            while True:
                n = active_count(be, pid)
                print(f"\r  active checks/builds/runs: {n} ({int(time.time() - t0)}s)   ", end="", flush=True)
                if n == 0:
                    print()
                    break
                if time.time() - t0 > a.timeout * 60:
                    print("\n  timeout reached; fetching what is there now")
                    break
                time.sleep(max(10, a.interval))
        print(f"Reading challenge {pid} ...")
        d = fetch_all(be, pid)
        if root is None:
            words = [re.sub(r"[^A-Za-z0-9._-]", "", w) for w in str(d["problem"].get("title", "")).split()]
            name = ""
            for w in [w for w in words if w]:
                if len(name) + len(w) + 1 > 40:
                    break
                name = f"{name}-{w}" if name else w
            root = Path.cwd() / (name or pid)
        root.mkdir(parents=True, exist_ok=True)
        if a.raw:
            be.raw_dir = root / "raw"
            wjson(root / "raw" / "page-state.json", s.state)
            wjson(root / "raw" / "all.json", {k: v for k, v in d.items()})
        wtext(root / "problem-id.txt", pid)
        if url:
            wtext(root / "problem-url.txt", url)
        write_site_json(root, d)
        write_pulled(root, d)
        print(f"  saved checks, runs list and content to {root}")
        got, wanted = download_runs(be, d, root, a.runs)
        print(f"  runs: {got}/{wanted} downloaded ({a.runs})")
        write_runs_index(root, d["runs"])
        sync_lines = sync_local(pdir, root, d, a.adopt) if pdir is not None else []
        write_reports(root, d, sync_lines)
        write_log(root)
    bad = sum(1 for _, ok, _ in LOG if not ok)
    print(f"\nDone: {root / 'report.md'}" + (f"  ({bad} calls failed: see fetch-log.md)" if bad else ""))
    if pdir is None:
        clone(root, d, a)
    return 0


def clone(root: Path, d, a):
    if a.no_clone or not a.clone:
        return
    v = d["version"]
    repo, commit = v.get("githubRepoUrl"), v.get("githubCommitHash")
    if not repo:
        return
    name = repo.rstrip("/").split("/")[-1].removesuffix(".git") or "repo"
    if (root / name).exists():
        print(f"{name}/ already exists, clone skipped")
        return
    subprocess.run(["git", "clone", "--recurse-submodules", repo, name], cwd=root, check=False)
    if commit:
        subprocess.run(["git", "-C", name, "checkout", "--detach", commit], cwd=root, check=False)


def cmd_list(a):
    with Session(QUEST_URL, headless=not a.headful, page_html_file=a.page_html) as s:
        be = Backend(s, None)
        args = {"status": a.status} if a.status else {}
        ok, val = be.call("problems:listByUser", args)
        if not ok:
            sys.exit(f"Could not list challenges: {val}")
    rows = sorted([p for p in val or [] if isinstance(p, dict)], key=lambda p: -(p.get("_creationTime") or 0))
    if a.json:
        print(json.dumps(rows, indent=2, ensure_ascii=False))
        return 0
    print(f"{'ID':34} {'Status':22} {'Lang':8} Title")
    for p in rows[: a.limit]:
        print(f"{p.get('_id', ''):34} {str(p.get('status', '')):22} {str(p.get('language', '')):8} {p.get('title', '')}")
    return 0


def cmd_discover(a):
    with Session(a.url or QUEST_URL, headless=not a.headful, page_html_file=a.page_html) as s:
        names = sorted(s.state)
        bundle_fns = set()
        for src in re.findall(r'src="([^"]+\.js)"', s.html)[:30]:
            full = src if src.startswith("http") else "https://shipd.ai" + src
            try:
                with urllib.request.urlopen(full, timeout=30) as r:
                    js = r.read().decode("utf-8", "replace")
            except Exception:  # noqa: BLE001
                continue
            bundle_fns |= set(re.findall(r'["\']([a-zA-Z][A-Za-z0-9_]*(?:/[A-Za-z0-9_]+)*:[a-zA-Z][A-Za-z0-9_]*)["\']', js))
            for mod, fn in re.findall(r"\b(?:api|[a-zA-Z_$][\w$]{0,3})\.([a-z][A-Za-z0-9]+)\.((?:get|list|fetch)[A-Z][A-Za-z0-9]*)\b", js):
                bundle_fns.add(f"{mod}:{fn}")
    out = ["# Backend functions seen", "", "## Embedded in the page", ""]
    out += [f"- `{n}` args {one_line(json.dumps((s.state[n] or {}).get('args')), 160)}" for n in names]
    out += ["", "## Referenced by the app's scripts (read functions only)", ""]
    out += [f"- `{n}`" for n in sorted(bundle_fns) if re.search(r":(get|list|fetch)", n)]
    text = "\n".join(out)
    Path("discover.md").write_text(text + "\n", encoding="utf-8")
    print(text)
    print("\nSaved to discover.md")
    return 0


def main():
    ap = argparse.ArgumentParser(description="Read-only Shipd Olympus fetcher (replaces the shipd CLI read commands).",
                                 formatter_class=argparse.RawDescriptionHelpFormatter, epilog=__doc__)
    ap.add_argument("command", nargs="?", choices=["fetch", "list"], default="fetch")
    ap.add_argument("--login", action="store_true", help="open a browser to log in and save the session")
    ap.add_argument("--url", help="challenge URL (any shipd.ai page URL that contains the challenge id)")
    ap.add_argument("--id", help="challenge id (32 characters)")
    ap.add_argument("--problem-dir", help="kit problem folder (workspace/problems/<slug>); output goes to its site/")
    ap.add_argument("--out", help="standalone output folder (default: ./<Title>)")
    ap.add_argument("--runs", default="new", help="new | current | all | none | <run id,run id>")
    ap.add_argument("--adopt", action="store_true", help="write the site's content into missing local files")
    ap.add_argument("--wait", action="store_true", help="wait until no check, build or run is active, then fetch")
    ap.add_argument("--interval", type=int, default=60, help="--wait poll interval in seconds (min 10)")
    ap.add_argument("--timeout", type=int, default=180, help="--wait timeout in minutes")
    ap.add_argument("--raw", action="store_true", help="also keep raw responses under raw/")
    ap.add_argument("--discover", action="store_true", help="list the backend functions the page uses")
    ap.add_argument("--status", help="list: filter by status (e.g. accepted)")
    ap.add_argument("--limit", type=int, default=50)
    ap.add_argument("--json", action="store_true", help="list: print JSON")
    ap.add_argument("--headful", action="store_true", help="show the browser window")
    ap.add_argument("--clone", action="store_true", help="standalone mode: clone the repo at the base commit")
    ap.add_argument("--no-clone", action="store_true")
    ap.add_argument("--page-html", help=argparse.SUPPRESS)  # tests / offline: a saved page instead of a browser
    a = ap.parse_args()
    if a.login:
        login(a.url)
        return 0
    if a.discover:
        return cmd_discover(a)
    if a.command == "list":
        return cmd_list(a)
    return cmd_fetch(a)


if __name__ == "__main__":
    sys.exit(main())
