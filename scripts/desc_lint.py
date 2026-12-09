#!/usr/bin/env -S python3 -I
"""Lint an Olympus task description (meta.md) against the platform prechecks and the kit rules.

    python3 -I scripts/desc_lint.py <meta.md> [--title Title.txt] [--max-req 10]

Exit 0 and print OK when nothing blocks. Warnings never fail the run, but read them.
The requirement estimate is a heuristic (the site's judge counts by form); treat a number near the cap as a risk.
"""
import argparse
import re
import sys

AI_WORDS = [
    "delve", "leverage", "leverages", "seamless", "seamlessly", "robust", "comprehensive", "crucial", "pivotal",
    "furthermore", "moreover", "additionally", "utilize", "utilizes", "facilitate", "facilitates", "ensure that",
    "it is important", "it's important", "note that", "keep in mind", "in order to", "a variety of", "plethora",
    "showcase", "underscore", "intricate", "tapestry", "realm", "landscape", "testament", "streamline", "empower",
    "holistic", "nuanced", "paramount", "notably", "essentially", "ultimately", "in conclusion", "overall,",
    "this ensures", "make sure to", "be careful", "should also", "additionally,", "as well as ensuring",
]
LEAK_WORDS = ["olympus", "shipd", "datacurve", "quest", "challenge", "hidden test", "grader", "benchmark",
              "agent", "llm", "the solver", "test.sh", "test patch", "solution patch", "reference solution"]
HINT_WORDS = ["included", "make sure", "be careful", "don't forget", "remember to", "the tricky", "the hard part",
              "hint", "you will need to", "you'll need to", "you need to modify", "in the file", "helper"]

ap = argparse.ArgumentParser()
ap.add_argument("path")
ap.add_argument("--title")
ap.add_argument("--max-req", type=int, default=10)
a = ap.parse_args()

raw = open(a.path, "rb").read()
errors, warns = [], []
try:
    text = raw.decode("utf-8")
except UnicodeDecodeError as e:
    print(f"FAIL not valid UTF-8: {e}")
    sys.exit(1)
for i, ch in enumerate(text):
    if ord(ch) > 126 or (ord(ch) < 32 and ch not in "\n\t"):
        line = text.count("\n", 0, i) + 1
        errors.append(f"non-ASCII/control char {ch!r} (U+{ord(ch):04X}) at line {line}")
        break
if "\r" in text:
    errors.append("CR characters present (use LF)")
if not text.endswith("\n") or text.endswith("\n\n"):
    warns.append("file should end with exactly one newline")

title = open(a.title).read().strip() if a.title else ""
words = len(text.split()) + len(title.split())
if words > 1000:
    errors.append(f"{words} words > 1000 hard cap")
elif words > 400:
    warns.append(f"{words} words: accepted texts are 200-340; long text rarely helps and raises the requirement count")
elif words < 150:
    warns.append(f"{words} words: probably under-specified (accepted texts are 200-340)")

if re.search(r"https?://|www\.", text):
    errors.append("URL present (solvers cannot fetch links)")
if re.search(r"^\s{0,3}#{1,6}\s", text, re.M):
    errors.append("markdown heading present")
if re.search(r"^\s*([-*+]|\d+[.)])\s+\S", text, re.M):
    errors.append("list item present (write prose; lists inflate the requirement count)")
if "```" in text or re.search(r"^( {4}|\t)\S", text, re.M):
    errors.append("code block present")
if "—" in text or "–" in text or " -- " in text:
    errors.append("dash connective present (em/en dash or ' -- ')")
if text.startswith("---"):
    errors.append("front matter present (meta.md is the body only)")
if re.search(r"\*\*[^*]+\*\*", text):
    warns.append("bold text present")

paras = [p for p in re.split(r"\n\s*\n", text.strip()) if p.strip()]
lines = [l for l in text.splitlines() if l.strip()]
if len(lines) > len(paras):
    wrapped = [l for l in lines if 60 <= len(l) <= 90]
    if len(wrapped) >= 3:
        errors.append("hard-wrapped lines (~60-90 chars): put each paragraph on one line")
if re.search(r"\n\s*\n\s*\n\s*\n", text):
    errors.append("runs of blank lines")
for p in paras:
    if len(p.split()) > 170:
        warns.append(f"wall-of-text paragraph ({len(p.split())} words)")

body = re.sub(r"`[^`]*`", "X", text)
body = re.sub(r"\b(e\.g|i\.e|etc|vs|ex)\.", r"\1", body)
body = re.sub(r"(\d)\.(\d)", r"\1\2", body)
sentences = [s for s in re.split(r"(?<=[.!?])\s+", body.strip()) if len(s.split()) >= 2]
if len(sentences) > 16:
    errors.append(f"{len(sentences)} sentences: Description Quality failed texts at 16; cut whole sentences")
elif len(sentences) > 14:
    warns.append(f"{len(sentences)} sentences: near the requirement-count line")

req_markers = 0
for s in sentences:
    low = s.lower()
    req_markers += 1
    req_markers += len(re.findall(r";", s))
    req_markers += max(0, len(re.findall(r"\b(should|must|will|would|shall)\b", low)) - 1)
req_estimate = round(req_markers * 0.6)
# The binding count is LEDGER.md § Requirements (scripts/ledger_check.py). This is only a form-based estimate,
# calibrated so that the accepted corpus scores 5-12.
if req_estimate > a.max_req + 2:
    errors.append(f"requirement estimate ~{req_estimate}: the text reads as too many separate asks; merge families or narrow scope")
elif req_estimate > a.max_req:
    warns.append(f"requirement estimate ~{req_estimate} > {a.max_req}: confirm LEDGER has <= {a.max_req} requirements and the form is narrative")

low = text.lower()
# Description Quality (Dec 2026): clear instructions, one purpose, no padding
unclear = sorted({w for w in ["you can", "you may", "feel free", "optionally", "if you want", "if you like", "you could"]
                  if re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low)})
if unclear:
    errors.append("unclear permission wording (DQ: give clear instructions): " + ", ".join(unclear))
soft = sorted({w for w in ["ideally", "consider", "might want", "should probably", "it would be nice", "preferably"]
               if re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low)})
if soft:
    warns.append("soft/unclear wording (DQ): " + ", ".join(soft))
also_n = len(re.findall(r"(?<![a-z])(also|additionally|in addition|as well)(?![a-z])", low))
if also_n >= 4:
    warns.append(f"{also_n} 'also/additionally' joins: check every requirement serves ONE purpose (DQ bundling)")
hits = sorted({w for w in AI_WORDS if re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low)})
if hits:
    warns.append("AI-stock words: " + ", ".join(hits))
leaks = sorted({w for w in LEAK_WORDS if re.search(r"(?<![a-z])" + re.escape(w) + r"(?![a-z])", low)})
if leaks:
    warns.append("authoring/leak words (fine only if repo vocabulary): " + ", ".join(leaks))
hints = sorted({w for w in HINT_WORDS if w in low})
if hints:
    warns.append("possible hints / HOW wording (shortens Orion runs): " + ", ".join(hints))
if re.search(r"\bnot (only|just)\b.*\bbut\b|\bisn't just\b|\bnot merely\b", low):
    warns.append("'not X but Y' contrast (humanizer §1)")
opens = [s.split()[0].lower() for s in sentences if s.split()]
for w in set(opens):
    if opens.count(w) >= 4 and w not in ("the", "a", "if", "it"):
        warns.append(f"{opens.count(w)} sentences open with '{w}'")

print(f"words={words} sentences={len(sentences)} paragraphs={len(paras)} requirement_estimate~{req_estimate}")
for w in warns:
    print("WARN", w)
for e in errors:
    print("FAIL", e)
if errors:
    sys.exit(1)
print("OK")
