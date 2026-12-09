# Anatomy of the 16 accepted problems (post 17 Nov 2026)

Measured from the patches in `corpus/`. Use it to calibrate a new problem before Stage 01. Numbers are approximate
(test markers counted by regex).

## 1. One line per problem

| Problem | Lang | Cat | Shape (see long-horizon §2) | Oracle (where expected values come from) | Sol files / areas | Tests |
|---|---|---|---|---|---|---|
| sirix drop revisions | jvm | feature | new op = existing ops minus side effects | same resource written natively with only the kept revisions; Full vs Incremental sizes | 36 / core, query, mcp, rest | 4 files, ~46 |
| sirix change versioning | jvm | feature | rewrite under a new config | native twin created with the target config from the start | 8 / core | 3 files, ~19 |
| sirix fork resource | jvm | feature | new op + 3 extra consumers (XQuery, REST, MCP) | original resource read at the same revision | 22 / core, query, rest, mcp | 7 files, ~38 |
| sirix conditional writes | jvm | feature | spec feature end to end (Java API + REST) | the repo's own specification text (JAPI-111) | 61 / core, rest | 30 files, ~95 |
| geode move to disk store | jvm | feature | live migration across storage + recovery | region contents/stats before the move; restart from the new store | 115 / geode-core main | 3 files, ~33 |
| teavm wasm cache | jvm | feature | cache that must equal a from-scratch build | from-scratch build of the same classes | 32 / core | 198 files (fixture classes), ~55 |
| ferret ReplaceFunction | go | feature | second door into the running VM | the same function written in the query | 49 / compiler, vm, engine, bytecode | 1 file, ~9 big tests |
| ferret Invoke | go | feature | second door (debugger) | the query calling the function itself | 18 / compiler, bytecode, debugger | 1 file |
| ferret MockFunction | go | feature | second door (debugger) | `RETURN <expr>` at the top of the FUNC body | 26 / compiler, bytecode, debugger | 1 file |
| ferret SORT+LIMIT | go | refactor | optimization, unchanged results | Basic vs Full on the same query; weak-pointer retention count; DSETLIM count | 22 / compiler, vm, runtime | 1 file, 58 |
| egglog fork schedule | rust | feature | language feature across flags (`--proofs`, `--term-encoding`, desugar) | sequential run of each branch; desugar round trip | 13 / core-relations, bridge, ast | 5 files, ~320 snapshot rows |
| fe range patterns | rust | feature | language feature parser→hir→mir→fmt/IDE, all targets | constant evaluation vs runtime; exhaustiveness diagnostics | 41 / parser, hir, mir, fmt | 18 files, ~107 |
| str0m FlexFEC | rust | feature | protocol feature (SDP, send, receive, RTCP) | the lost packet itself; RFC 8627 layouts | 19 / format, change, rtp, session | 1 file, ~17 |
| prql source map | rust | feature | second output that must agree with `compile` | the SQL text `compile` returns | 32 / prqlc, parser | 194 files (many snapshots) |
| rhai artifact modules | rust | feature | writer whose reader must equal the walker | the self-contained AST under the tree walker | 22 / grain bytecode, format, eval | 1 file, ~34 |
| ladybug one-direction rels | cpp | feature | second storage mode = `'both'` twin | the same statements on a `'both'` table, generated with the pristine binary | 43 / binder, parser, catalog, wal, storage, processor | 19 files, 110 |

## 2. What every one of them has in common

1. **The repository is the oracle.** None of the 16 asks the judge to trust a hand-typed answer for the main
   behaviour: there is always a twin (native resource, `'both'` table, Basic mode, from-scratch build, walker, `compile`).
2. **≥ 3 layers reworked.** The smallest (sirix change versioning, 8 files) still rewrites page storage, index leaves,
   config and the resource manager. Solutions touch 8–115 files, typically 20–45.
3. **Modes named in the text.** "Json and Xml", "FILE_CHANNEL or MEMORY_MAPPED", "all types of versioning",
   "on all targets", "`--term-encoding` and `--proofs`", "inner loops, after COLLECT, inside functions … after
   serializing to JSON or msgpack", "under `no_function` and `no_object`". Each mode is a reason for Orion to read more.
4. **Public names only where tests call them.** Exact Java/Go/Rust signatures in backticks; never a private helper.
5. **Error behaviour in one sentence per family**, using exception types, never message text.
6. **200–334 words, 7–17 sentences, prose only.** No headings, no lists (egglog's 3-bullet list is the only exception
   and predates the current DQ check).
7. **Test file names carry a random hex suffix**, per file or per directory (`_5d2e_`, `3f8b1d`, `rel_storage_direction_a3f91c/alter_258211.test`).
8. **`test.sh` is 126–322 lines** and always: parses args in any order, absolute output path, fills a failing
   JUnit entry for every declared new test that did not run, skips flaky/network upstream tests **by exact name** with a reason.
   Isolation of new tests from `base`: Go build tag (ferret LIMIT), moving/stashing the new file in base (geode, sirix),
   separate test binary/filter (nextest `-E`, `--test`), separate test directory.
9. **The solution leaves existing tests alone** except mechanically forced maintenance (prql/fe snapshot regeneration,
   ferret compile fixes); ladybug's one contract-changed `copy.test` case was excluded from `base`.
10. **Docs/CHANGELOG** updated in 12 of 16 solutions.

## 3. Use it

Before writing Stage 01, fill this row for your own idea. If any column is weaker than every row above
(oracle hand-typed, < 3 layers, no modes, > 340 words), fix the idea first.
