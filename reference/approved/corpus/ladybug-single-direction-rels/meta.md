---
Repository: https://github.com/ladybugdb/ladybug
Issue:
Commit: 36d24bb149979882620a7c56ed9ae89bc292d44f
Language: cpp
Title: Let one-direction rel tables handle every statement and change direction in place
Category: Feature Request
Submission: https://shipd.ai/quests/olympus/challenges/kh77t5vmy2ndtk3f0zw19s01858jspne
Account: killer34
Submitted:
Last Update: 2026-11-22T23:40:00
Quest: Olympus
Status: Draft
Reviewer:
---

# Problem Description

Any rel table with storage_direction 'fwd' or 'bwd' is expected to act the same as one defined with 'both' (the default), except of course that only columns for the relevant direction will be stored, that is, shown by CALL storage_info. So all of the following statements should be legal on such a rel table and produce identical results, including any error, to those on the corresponding 'both' table.

These include all MATCH and OPTIONAL MATCH, directed either way or with no direction, over only such rel tables and over combinations of different directions, with labels or no label, including within EXISTS() and COUNT(); variable length and shortest paths; CREATE, MERGE, SET, DELETE its rels; COPY from queries to such a table; CREATE REL TABLE ... AS to create such a table; DELETE, DETACH DELETE nodes of connected node tables; CREATE CONSTRAINT ... IS UNIQUE, including the associated writes. 

They should all work within user-defined transactions and persist after closing and reopening the DB. Exporting then IMPORT DATABASE of the DB should result in a table with the original storage direction.

It should be possible to alter the storage_direction of a current rel table to 'fwd', 'bwd', or 'both' (for example ALTER TABLE knows SET (storage_direction='bwd')). After this statement, CALL table_info will show this in its storage_direction column, all of the above statements will continue to work and return identical results, and at the next or subsequent checkpoints CALL storage_info should show only the appropriate columns. Of course, if rolled back, the storage direction reverts. Any other value will result in the same error as for CREATE REL TABLE, while specifying any other option, or applying it to a node table, is an error.

---

# Notes

## Horizon gate

- **Core component:** the rel storage and scan layer (`src/storage/table/rel_table.cpp`, 1,239 lines at
  the pin and 1,750 after, over `csr_node_group.cpp`, 1,931 lines, and `local_rel_table.cpp`), the
  checkpoint path that persists it (`RelTable::checkpoint`, `Checkpointer`, and the checkpoint drain in
  `transaction/transaction_manager.cpp`, 791 lines), and the ALTER pipeline end to end (`Cypher.g4` and the
  generated parser, `transform_ddl.cpp`, `bind_ddl.cpp`, 1,231 lines, the catalog alter in
  `table_catalog_entry.cpp`/`catalog_set.cpp`, the generated WAL record and its TypeSpec template, the
  `Alter` operator). A single-direction table has one CSR. Every consumer that asks for the other
  direction either throws ("Failed to get bwd data ... please set the storage direction to BOTH"),
  indexes past a one-element vector (local indexes, GDS iterators), or silently skips the work (batch
  DETACH DELETE, multiplicity checks). `RelTable::deserialize` rebuilds one `RelTableData` per direction
  the catalog declares, so a catalog-only direction change is read back as the wrong CSR after the next
  checkpoint and reopen.
- **Existing features it must keep working with:** every pattern shape the binder accepts (directed both
  ways, undirected, label alternatives and unlabeled rels, multi-hop, OPTIONAL MATCH, EXISTS/COUNT
  subqueries, variable-length with rel/node predicates, SHORTEST/ALL SHORTEST/WSHORTEST), the count and
  degree fast paths the optimizer plans over CSR metadata, rel CREATE/MERGE/SET/DELETE, node
  DELETE/DETACH DELETE (single and batched executors, WAL replay of detach deletes), COPY and
  `CREATE REL TABLE ... AS` (multiplicity checks, the copied-tuples message, UNIQUE validation), UNIQUE
  constraints, explicit transactions (local storage), rollback, checkpoint, reopen and WAL replay, and
  EXPORT/IMPORT DATABASE (native import and icebug-disk mount). The description reaches them through the
  repository's own statement set ("MATCH and OPTIONAL MATCH ... EXISTS and COUNT subqueries ...
  variable-length and shortest path patterns ... CREATE, MERGE, SET and DELETE ... COPY ...
  CREATE REL TABLE ... AS ... DELETE and DETACH DELETE ... CREATE CONSTRAINT", then "every statement
  above" for the ALTER).
- **Modes that must agree:** the three storage directions (`'fwd'`, `'bwd'`, `'both'`, the oracle);
  declared vs physically stored directions between an ALTER and the next checkpoint; committed CSR data vs
  a transaction's local rels; the extend operator vs the GDS recursive joins vs the count/degree
  operators; single-row vs batched node deletes; CREATE/MERGE vs COPY vs CTAS inserts; in-session vs
  reopened (WAL replay, checkpoint); native IMPORT vs icebug-disk mount of the same export.
- **Why a naive version breaks the repository's own tests:** dropping the binder guards alone turns
  refusals into runtime failures and wrong results (correlated OPTIONAL MATCH/EXISTS throw, the GDS
  iterator vector of a bwd-only table is indexed by direction, local rel indexes sit at the wrong slot,
  batched DETACH DELETE returns early and leaves dangling rels); making every consumer ask for both
  directions regresses icebug-disk tables (the FWD-default full suite fails
  `ice_disk_complex_queries` that way); storing both directions "to be safe" breaks the existing
  `storage_info`/`table_info`/`copy.test` expectations; an ALTER that only rewrites the catalog
  corrupts the table at the next checkpoint and reopen, and one that rebuilds storage inside the
  statement breaks ROLLBACK and races readers that a checkpoint lets run; COPY that plans the declared
  directions fails on a table whose storage has not caught up. Existing suites (`dml_rel/copy.test`,
  `dml_rel/uncommitted_parallel_rels.test`, `shortest_path/single_pair_bidirectional.test`,
  `ddl/constraint.test`, `ice_disk/*`, `copy/export_import_db.test`, `transaction/ddl/ddl_empty.test`)
  pin behaviour that must survive.
- **Why grep-and-edit is not enough:** the guard messages are in the binder, but the failures surface in
  storage, execution and checkpointing. A solver has to learn the CSR scan protocol (bound-node batches,
  committed then local sources, multi-table scanners), find every consumer that indexes per-direction
  state, regenerate the parser and the WAL record code, learn how a checkpoint serializes tables and
  which transactions may still run during one, and only running each statement shape against a
  `'both'` twin (and reopening) shows the silent failures.

## Scope

One promise: a rel table's storage direction is a storage choice only. Rel tables declared `'fwd'` or
`'bwd'` (at creation, by CTAS, or by `ALTER TABLE ... SET (storage_direction = ...)`) answer every listed
statement exactly as the `'both'` table does, store only their declared direction (from the next
checkpoint after an ALTER), and keep it across reopen and EXPORT/IMPORT.

## Reference solution

| Area | Files | What changed |
|---|---|---|
| Binder | `rel_expression.cpp`, `bind_graph_pattern.cpp`, `bind_ddl.cpp` | native tables extend both ways; constraint and pattern guards removed; `bindSetOptions`; CTAS passes its declared direction to the copy plan |
| Parser | `Cypher.g4` (+ regenerated `third_party/antlr4_cypher`, `scripts/antlr4`), `transform_ddl.cpp`, `alter_info.h`, `alter_type.h` | `ALTER TABLE t SET (options)` |
| Catalog / WAL | `table_catalog_entry.cpp`, `catalog_set.cpp`, `rel_group_catalog_entry.*`, `bound_alter_info.*`, WAL TypeSpec + generated `alter_table_entry_record.cpp` | new alter type, setter, serialization; `toCypher` emits a single direction |
| Storage | `rel_table.{h,cpp}`, `local_rel_table.cpp`, `unique_constraint_checker.cpp`, `planner_stats.cpp` | reverse scans through a per-transaction (shared for read-only snapshots) reverse adjacency; deletes, detach deletes, multiplicity and degree APIs for the unstored side; checkpoint reconciliation that builds a declared direction from the stored one and reclaims an undeclared one; cached reverse adjacencies released at checkpoint |
| Transactions | `transaction_manager.{h,cpp}` | a checkpoint that reconciles directions drains read transactions first and an automatic one defers instead; in-memory databases reconcile at CHECKPOINT and at an automatic checkpoint with no transaction open |
| Execution | `rel_batch_insert.{h,cpp}`, `plan_copy.cpp`, `map_copy_from.cpp`, `on_disk_graph.cpp`, `bidirectional_sp.cpp` | COPY partitions by the stored directions; unstored-side multiplicity on COPY; GDS walks both ways for native tables only |
| Export/import | `export_db.cpp`, `bind_import_database.cpp` | the direction rides in the export's WITH clause; native import keeps it, icebug mount drops it |
| Baseline | `test/test_files/dml_rel/copy.test` | its one case pinned the old rejections; updated to the new results (excluded from `base`) |

Meaningful production lines (non-blank, non-comment, generated files excluded): 1,004 (842 not counting brace-only lines), across the binder, parser, catalog, WAL, storage, transaction manager, planner, processor and GDS graph view.

## Tests

`test/test_files/rel_storage_direction_a3f91c/` (110 cases, all red at the pin, all green with the
reference). Each template statement runs on a `'fwd'` and a `'bwd'` table (ALTER files: all six
transitions); the expected output of every oracle file comes from running the same statements on the
`'both'` table with the pristine binary (`E2E_REWRITE_TESTS=1`), with ALTER statements replaced by
`RETURN 0`. `storage.test` and `alter_storage.test` are hand-written (direction-specific output).

| File | Cases | Clause it rests on |
|---|---|---|
| match.test | directed from either end, undirected, two-hop, OPTIONAL MATCH and subqueries, variable length, TRAIL/ACYCLIC, shortest paths, a rel table with several pairs | P1 "produce identical results, including any error"; P2 "all MATCH and OPTIONAL MATCH, directed either way or with no direction ... including within EXISTS() and COUNT(); variable length and shortest paths" |
| mixed.test | label alternatives and unlabeled relationships over a fwd and a bwd table | P2 "over combinations of different directions, with labels or no label" |
| write.test | CREATE/MERGE, SET, DELETE rels, DELETE/DETACH DELETE nodes, multiplicity on CREATE and COPY, COPY, CTAS | P2 "CREATE, MERGE, SET, DELETE its rels; COPY from queries to such a table; CREATE REL TABLE ... AS to create such a table; DELETE, DETACH DELETE nodes of connected node tables"; P1 "including any error" |
| constraint.test | UNIQUE on a property and on endpoints with existing data | P2 "CREATE CONSTRAINT ... IS UNIQUE, including the associated writes" |
| transaction.test | uncommitted changes, reopen, checkpoint, EXPORT/IMPORT round trip | P3 "work within user-defined transactions and persist after closing and reopening the DB", "Exporting then IMPORT DATABASE" |
| storage.test | stores declared direction only; CTAS; EXPORT/IMPORT keeps the direction | P1 "only columns for the relevant direction will be stored, that is, shown by CALL storage_info"; P2 CTAS; P3 "a table with the original storage direction" |
| alter.test | read/write after ALTER, ALTER inside a transaction, rolled back, twice before a checkpoint, constraints kept, rel table with several pairs | P4 "all of the above statements will continue to work and return identical results", "if rolled back, the storage direction reverts"; P3 |
| alter_storage.test | table_info at once and after reopen, storage_info after checkpoint, rollback keeps direction, rejected settings | P4 "CALL table_info will show this", "at the next or subsequent checkpoints CALL storage_info should show only the appropriate columns", "if rolled back, the storage direction reverts", "Any other value will result in the same error as for CREATE REL TABLE, as will specifying any other option, and applying it to a node table" |

## Description (user's text, 2026-11-23)

The body is the user's own text, which passed the description checks; it is kept word for word. Edits: none to
words or spacing; each paragraph is one line.

Readings and the tests that rely on them:
- "COPY from queries to such a table" could cover only COPY from a subquery. Every COPY in the suite now reads a
  subquery (`COPY ... FROM (LOAD FROM "<fixture>.csv" (header = false) RETURN *)`), which both readings cover
  (write `CopyRels`, `MultiplicityOnCopy`; constraint cases; storage `StoresDeclaredDirectionOnly`; alter
  `AlterThenReadAndWrite`, `AlterRelGroupWithSeveralPairs`).
- "at the next or subsequent checkpoints" is read as the next checkpoint and every later one ("next" settles
  it); alter_storage `StoresAlteredDirectionAfterCheckpoint` checks after the first CHECKPOINT and after reopen.
- Fairness probe for the COPY reading: a reference that rejects file-sourced COPY into fwd/bwd tables (verified
  active) passes every COPY-clause test; only the four EXPORT/IMPORT cases fail, because IMPORT DATABASE loads its
  data with COPY from the exported files, and those cases rest on P3's IMPORT sentence.
- "as will specifying any other option, and applying it to a node table": CREATE REL TABLE has no error for an
  unknown option, so the clause is read as "is rejected"; alter_storage `RejectsOtherSettings` only asserts that
  both statements fail (`error(regex) .+`). The exact message is asserted only for an invalid value, where the
  text names CREATE REL TABLE's error and the test runs both statements.

## Evidence

- Four-state proof on the uploaded bytes (test.patch `66c5462f`, solution.patch `a8fecd89`), run as uid 4242
  inside `unshare -n` on a world-writable tree like the image's: state 1 `base` rc 0, 367 pass and 3 repository
  `DISABLED_` skips (170 s), `new` rc 1 with 110/110 failing; state 2 `base` rc 0 with the identical 370
  identities (266 s, after a 469 s incremental rebuild), `new` rc 0 with 110/110 passing, and again on a rerun.
  Local compiler GCC 13; the image uses GCC 14. Times are this WSL box, about 2x slower than the platform.
- Full e2e suite on the reference, default `'both'` build: 2,290 ok; failures only the pre-patch
  `copy.test`, a parquet fixture absent from the mirror (`dictionary_bug~orb383_*`) and three
  extension-install tests that need network, all failing at the pin too.
- Full e2e suite on the reference built with `LBUG_DEFAULT_REL_STORAGE_DIRECTION=FWD` (every rel table
  in every repository test becomes fwd-only): 2,275 ok; the remaining failures print the storage
  direction (`table_info`, `storage_info`) or were the CTAS and icebug-disk gaps fixed since.
- Optimizer-shaped queries (count, active-bound count, degree top-k, extend and anti-edge chains,
  reachable and grouped reachable counts) give identical output on fwd, bwd and both tables.
- Timing (600K rels): 40 auto-commit backward point lookups 4.4 s on fwd-only vs 0.3 s on both before
  the read-only adjacency sharing; full backward walks 1.9 s vs 1.5 s; a 50K-degree hub walked backwards
  with a property 0.17 s vs 0.09 s.
- Mutation ladder on the reference (new suite, 110 cases): no checkpoint reconciliation, 16 fail;
  COPY planning the declared instead of the stored directions, the run crashes; export dropping the
  direction, 2 fail; CTAS dropping it, 4 fail; ALTER leaving the catalog at `'both'`, 8 fail; local
  rel index kept for the stored direction only, the run crashes.
- Pre-existing, out of scope: `ALTER TABLE ... ADD FROM ... TO ...` after `ALTER TABLE ... DROP <prop>`
  segfaults at the pin on any rel table.

## Authoring notes

- The base image is Debian 12, whose GCC 12 lacks C++20 `<format>` (`assert.h` failed first). The Dockerfile
  installs GCC 13+ (distro if available, the toolchain PPA on Ubuntu, trixie's gcc-14 pinned at priority 100 on
  Debian), points `/usr/local/bin/{cc,c++,gcc,g++}` at it and checks `<format>` before building. Image built
  2026-11-23 in 1008 s.
- The first platform image build (v0, `-j$(nproc)` on a many-core builder) died compiling the generated
  `cypher_parser.cpp` with no compiler message, an out-of-memory kill. The Dockerfile and `test.sh` now size
  build parallelism from available memory (2 GB per job, the smaller of `MemAvailable` and the cgroup limit) and
  resume at lower parallelism if a job is still killed. `base` also drops the LDBC-scale and large-scan cases
  (`*ldbc_sf01*`, `match~multi_label_large`, `insert_rel_str_1000_1000_1`) so the state-2 rebuild plus `base`
  stays well inside the 10-minute limit.
- `test.sh` `base` restores every pre-existing test file from the pin commit before running and puts the
  candidate's copies back afterwards; it excludes `dml_rel~copy.CopyRelSetStorageDirection`, whose
  expectations the task changes.
- The Dockerfile installs a JDK and the ANTLR 4.13.1 jar (hash-checked, gitignored path) so an edited
  `Cypher.g4` regenerates offline; the reference ships the regenerated parser and `hash.md5`, so grading
  never needs Java.
- The WAL record file is generated from TypeSpec; the hand edit matches `scripts/generate_wal_typespec.py`
  output (run with `tsc-py`) up to clang-format whitespace.
