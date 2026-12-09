# Repo shortlist — checked 2026-11-30

Method: shallow clone of each candidate (last commit, licence text, AI-tool markers at the root, AGENTS.md content),
GitHub page for stars, and a code probe for the idea direction where marked "probed". What was NOT checked: the live
site box (block list, per-repo task caps), how many Olympus tasks already sit on each repo, and upstream PRs/issues in
full. Before investing hours: run Stage 00 upstream clearance, then a 0.5-token prechecks probe (sketch + smallest
honest test file) to see the plagiarism / "similar idea" read and the Predicted Orion run length.

Already used by accepted problems in our corpus (avoid unless the idea is clearly distinct): sirix, ferret, geode,
teavm, egglog, fe, str0m, prql, rhai, ladybug, hibernate.

## Tier A — recommended, idea direction probed in code

| Repo | Lang | Stars | Licence | Last commit | Root AI markers |
|---|---|---|---|---|---|
| tetratelabs/wazero | Go | 6.4k | Apache-2.0 | 2026-11-30 | none |
| dop251/goja | Go | 7.2k | MIT | 2026-11-27 | none |

### tetratelabs/wazero — WebAssembly runtime (decoder, validator, interpreter engine, wazevo compiler with amd64/arm64 backends, host API)
- Shape: a standard feature end to end, with **two engines that must agree** (interpreter vs compiler) — the
  "second door" shape, plus the str0m-style "protocol feature end to end".
- Probed gap: **multiple memories (Wasm 3.0 multi-memory)**. `internal/wasm/module_instance.go:185` says
  "We Assume that we have at most one memory"; `func_validation.go` reads memory indexes for `memory.copy`
  only as reserved zeros. Every load/store/`memory.*` instruction, the validator, both engines, imports/exports and
  `api.Module` memory access would have to change.
- Oracle: the repo adds each proposal as `internal/integration_test/spectest/<proposal>/` (threads, tail-call,
  exception-handling, extended-const, typed-function-references): the official spec tests are the precedent oracle;
  interpreter vs compiler agreement is the second one.
- Alternative idea: memory64 (`5edf983 wazevo: load the full 64-bit memory length` is preparatory work — check it first).
- Risks: confirm no open/closed PR or maintainer ruling on multi-memory; keep the requirement count ≤ 10 (one family per
  instruction group, not per opcode); arm64 backend compiles but tests run on amd64 only.
- Length forecast: LONG (decoder + validator + 2 engines + SSA lowering + API; Go).

### dop251/goja — ECMAScript engine in Go (parser, compiler to bytecode, VM, builtins)
- Shape: language feature through parser → compiler → VM → builtins, like ferret (4 accepted ferret tasks are Go VM work).
- Probed gap: **Explicit Resource Management (ES2026: `using`, `await using`, `Symbol.dispose`,
  `Symbol.asyncDispose`, `DisposableStack`, `AsyncDisposableStack`, `SuppressedError`)**. No trace in the source; the
  tc39 runner lists `explicit-resource-management` in its excluded features (`tc39_test.go`). Other excluded features
  that could be problems: `resizable-arraybuffer`, `regexp-modifiers`, `Array.fromAsync`.
- Oracle: the spec plus the tc39 test262 vectors (the repo already runs test262 from a pinned checkout; vendor the needed
  files into the test patch so the run stays offline).
- Risks: README asks contributors to discuss fixes first (not a rejection, but read the issues for any ruling on these
  features); tests must cover scope exit through normal completion, `break`/`return`/throw, generators and async
  functions without inventing policy beyond the spec.
- Length forecast: LONG (scoping in the compiler, try/finally-like unwinding in the VM, new builtins, async path; Go).

## Tier B — eligible on the static box, idea still to find (Stage 00 needed)

| Repo | Lang | Stars | Licence | Last commit | Root AI markers | Why it can work |
|---|---|---|---|---|---|---|
| orientechnologies/orientdb | Java | 5.0k | Apache-2.0 | 2026-11-30 (very active) | none | multi-model DB: JavaCC SQL grammar, executor, storage/WAL, indexes, Lucene, distributed. Java = best length odds |
| graphhopper/graphhopper | Java | 6.7k | Apache-2.0 | 2026-11-30 | none | routing engine: graph storage, import, CH/LM preparations, custom models; "a second algorithm must give the same route" |
| dolthub/go-mysql-server | Go | 2.7k | Apache-2.0 | 2026-11-30 | none | SQL engine: analyzer, planner, exec, memory backend. Parser lives in another repo (dolthub/vitess): avoid ideas that need grammar changes |
| dolthub/doltgresql | Go | 2.1k | Apache-2.0 | 2026-11-30 | none | Postgres-compatible engine with its own parser in-repo; Postgres behaviour is the oracle |
| cue-lang/cue | Go | 6.2k | Apache-2.0 | 2026-11-30 | none | language evaluator, exporter, encoders; semantics are subtle, keep ideas closed |
| gluesql/gluesql | Rust | 3.1k | Apache-2.0 | 2026-11-27 | AGENTS.md (weak, benign) | SQL engine with 13 storages: "every storage must agree" shape (e.g. only memory/redb/redis/shared-memory/slatedb/sqlite implement transactions) |
| oxigraph/oxigraph | Rust | 2.0k | Apache-2.0 / MIT | 2026-11-29 | AGENTS.md (weak, benign) | SPARQL/RDF store; W3C test suites already bundled as the oracle |
| rune-rs/rune | Rust | 2.3k | Apache-2.0 / MIT | 2026-11-29 | none | embedded language: compiler + VM (rhai precedent shape) |
| hickory-dns/hickory-dns | Rust | 5.4k | Apache-2.0 / MIT | 2026-11-30 | none | DNS protocol, resolver, server, DNSSEC; RFC as oracle (str0m precedent shape) |
| fjall-rs/fjall | Rust | 2.3k | MIT / Apache-2.0 | 2026-11-04 | none | LSM storage: journal, compaction, recovery |

## Rejected today (do not spend time)

| Repo | Reason |
|---|---|
| ArcadeData/arcadedb | `.claude/` + `CLAUDE.md` at root (strong + weak marker) |
| apache/jena | `.claude/` + `AGENTS.md` |
| GreptimeTeam/greptimedb, apache/fory | `.agents/`, `.claude/`, AGENTS.md, CLAUDE.md |
| eclipse-rdf4j/rdf4j, questdb/questdb | `.claude/` + `.codex/` (+ md files) |
| crate/crate | AGENTS.md restricts AI-generated contributions → park |
| apache/calcite | AGENTS.md + CLAUDE.md (two weak markers: borderline, and very crowded) |
| rqlite/rqlite | CLAUDE.md + `.github/copilot-instructions.md` (borderline) |
| JanusGraph/janusgraph | "Apache-2.0 and CC-BY-4.0" dual-scope licence: risky for the compliance check |
| apache/kvrocks, lancedb/lance, risor-io/risor | AGENTS.md addressed to AI agents (weak marker; content benign). Usable, lower priority |
