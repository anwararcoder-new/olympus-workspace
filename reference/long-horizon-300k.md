# Long horizon: designing for 300K (supersedes long-horizon-256k.md)

Live "Long Orion runs" row: every Orion solve ≥ the bar; with no Orion solve, the shortest Orion run ≥ the bar.
Shipd now says **design for 300K**. The kit target is a forecast ≥ 300K for a *competent, efficient* Orion solve.
The rules from `long-horizon-256k.md` still hold; this file adds what changed.

## 1. The arithmetic

- Orion compacts at about **244K** (measured on basex: 244,071 / 244,179 / 244,633). A run that never compacts ends ≤ ~247K.
- After compaction the next window restarts at ~10K and grows ~2–3K per request.
- Sequence length = sum of each window's largest request. So one compaction + a second window that peaks at ≥ ~56K
  gives ≥ 300K. In practice: **the solver must still have substantial reading, editing and test cycles to do after it
  has already filled one full window.**
- Evidence: accepted Orion solves 302K, 362K, 455K. The 302K one would barely pass a 300K bar. Basex: a correct solve
  at 240,632 (no compaction, 3.4K short of compacting) blocked the old 256K bar; failing compacted runs were 377–431K.

### Measured on the approved corpus (Orion runs with a trajectory, 2026-11)

| Outcome | Sequence length | Windows (K) |
|---|---|---|
| solve | 353,335 / 362,074 / 383,356 / 448,471 | 250+103 / 245+117 / 248+136 / 247+201 |
| fail, compacted | 290K–444K | first window 246–251K, second 41–197K |
| fail, never compacted | 205K / 219K / 231K | one window |

Every accepted Orion solve had a second window ≥ 103K, i.e. ~50 % more work after the first compaction. That is the
shape to design for: **a solver that has read one full window still has a large, necessary part of the job ahead.**

## 2. What produces it (and what DQ now forbids)

Allowed (one purpose, naturally large):
- One outcome that must hold across **≥ 3 layers that each need rework** and **several named modes** (storage modes,
  versioning types, backends, targets, sync/async, every door: command/function/API/REST).
- A twin/oracle shape ("must equal X across every mode") where the solver has to read X's code in each layer to match it.
- Lifecycle depth: create → update → flush → rebuild → failure, each with state that must stay consistent.

Forbidden (Description Quality, Dec 2026):
- **Bundling** unrelated changes that don't serve the one purpose.
- **Sequence-length hacking**: adding reading or work the purpose does not need.
- Vague permissions ("you can …") that leave the solver to decide scope.

The tension is resolved at Stage 00: pick an idea whose *single* purpose is big. If the coherent outcome is small,
pick another idea; never grow it with side features.

## 3. Stage-00 forecast for 300K (replaces §3 of the 256K file)

1. List the files a competent solver must read to be confident, per layer and per mode; estimate tokens (~10/line).
2. Forecast = 69K + 1.16 × necessary reading, plus writing and test cycles. Require **≥ 330K** for LONG (margin over 300K);
   280–330K = EDGE; < 280K = SHORT.
3. **Collapse probes (both kinds):**
   a. Reuse shortcut: redirect/shim the existing code; how many lines?
   b. **Independent simpler design**: could a solver build its own smaller structure (own index, own tree, own cache)
      that satisfies every sentence without reading the twin's layers? Basex run 3 did exactly this in 240K.
   If either reaches the outcome without a full window of reading → SHORT.
4. Shortcut-resistance must come from **stated, observable** behaviour (modes, lifecycle moments, parity of listings and
   statistics), never from hidden requirements.

## 4. Platform gates

- Prechecks → Predicted Orion run length: any warning → back to Stage 00.
- Quick check: ONE Orion run. Solved without compaction → stop (task too local). Solved compacted but < 300K → the
  second window was too thin: the idea needs more necessary post-window work; rethink before buying more.
- Each short Orion solve stays in the cohort and blocks the row for that version.

## 5. Write the description for length (WHAT, not HOW)

- Name modes, doors, lifecycle moments and listings the promise covers (that is WHAT and forces reading).
- Never name internal classes, files, the hard part, or the method.
- No "X included" hints; each one shortened Orion runs by ~70K on hibernate.
