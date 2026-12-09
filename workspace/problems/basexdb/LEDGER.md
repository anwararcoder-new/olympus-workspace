# LEDGER — basexdb

Private authoring record. Never upload. Never copy into the repo.

Rebuilt on 2026-12-09 from the site (v6.0 draft): description (meta.md) and the tests in test.patch. Only Purpose,
Requirements, Rule matrix, Predictions and History were rebuilt; the other sections were lost with the local files.

## Requirements (<= 10)
| R# | observable promise | sentence in meta.md (quote) | basis (SELECTED / REPOSITORY / AUTHORITY) |
|---|---|---|---|
| R1 | After the same updates (ADD, DELETE, CREATE INDEX, XQUF, db:optimize; with and without UPDINDEX; with AUTOFLUSH off before and after FLUSH / db:flush), INFO DB, every database property and the facets match the disk database | "any series of commands and queries run against this data should produce identical results" | SELECTED OUTCOME (disk database is the oracle: REPOSITORY) |
| R2 | Every way a disk database creates and drops a full-text index (CREATE DB with FTINDEX, empty database then ADD, CREATE INDEX / DROP INDEX FULLTEXT, OPTIMIZE with FTINDEX, db:optimize with ftindex) works in main memory, and db:info, INFO DB and INFO INDEX report it the same way | "All methods of creating and dropping a full-text index that a disk-based database allows also work here" | SELECTED OUTCOME |
| R3 | Full-text expressions and ft: functions return the disk results for every combination of index options (language, stemming, case, diacritics, stop words, FTINCLUDE, FTMIXED) and query options (match options, wildcards, fuzzy, modes, positional filters, operators, scores, ft:mark / ft:extract / ft:tokens, thesaurus taken from a database) | "all legal full-text expressions and functions return identical results regardless of the index and query options" | SELECTED OUTCOME |
| R4 | Full-text results stay identical after document and node updates, with and without UPDINDEX (also over generated update histories and AUTOOPTIMIZE), and after a following OPTIMIZE | "and after updates (with or without UPDINDEX) and a subsequent OPTIMIZE" | SELECTED OUTCOME |
| R5 | INFO DB, db:info and db:property report a thesaurus index in main memory exactly when the disk database does, across updates, OPTIMIZE, db:optimize, CREATE/DROP INDEX and OPTIMIZE ALL | "INFO DB, db:info and db:property report a thesaurus index exactly when they would for the disk-based database" | SELECTED OUTCOME |
| R6 | Binary and value resources: the commands (BINARY PUT/GET, ADD with raw input or ADDRAW, PUT, RENAME, DELETE, DIR, LIST, EXPORT, INFO DB) and db: functions (put-binary, get-binary, put-value, get-value, add, put, rename, delete, exists, type, content-type, list, list-details, dir, info, export) give the disk results, including large binaries, trailing slashes and directory modification dates | "All legal commands and db: functions work equally well with binary and value resources, returning the same results" | SELECTED OUTCOME |
| R7 | A document and a binary or value resource that share a path (replace on/off, rename onto a path, delete) behave as on disk, and every error raised by resource operations has the disk error and message | "This includes the result of a document and a resource sharing a path, and any errors (and their messages) arising during operations" | SELECTED OUTCOME |
| R8 | OPTIMIZE ALL leaves the main-memory database as it leaves the disk database: node ids and pre values, element and attribute names, documents, resources, indexes, facets, properties, options taken from the session and from the database, stop words; and it raises the disk errors (database pinned by a query, opened by another session) | "An OPTIMIZE ALL on a main-memory database leaves it in the same state as OPTIMIZE ALL leaves the equivalent disk-based database, including the node ids and the element and attribute names it returns" | SELECTED OUTCOME |
| R9 | No file or directory is created in the database path or the temporary directory while a main-memory database exists (large full-text index, index built in parts, MAINMEM switched off with a memory limit of 0), except the files an export writes to its target | "No files should be written to disk while the main-memory database exists, not even temporary ones, other than as a result of exporting it to its target" | SELECTED OUTCOME |

Sentences with no requirement of their own: "At present, main-memory databases will not take ..." (the base state, red
in every test) and "Operations relating to the database itself rather than its data ... are not part of this task"
(scope exclusion, no test may depend on those operations).

## Rule matrix (every authored test id appears exactly once here)

Oracle for every row: `compare()` runs the same scenario on a disk database (the repository's own behaviour gives the
expected values) and then on a main-memory database, and asserts every recorded step equal. During the main-memory run
`Watch` asserts that nothing was created in the database path or the temporary directory (R9 is checked in every test).
`test.sh new` sets a segment threshold of 64 (full-text segments are written and merged), a private java.io.tmpdir, and
counts a test as passed only if it reached `completed()`.

Base-red evidence: site Verify Tests (2026-12-09) — on the clean repo 18 tests, 18 failed. Causes at the pin (from the
Scope Gate reading and the pinned sources): `MemData.createIndex` throws NO_MAINMEM for FULLTEXT; binary storage in
main memory is rejected (NO_MAINMEM / DB_MAINMEM_X); `OptimizeAll` rejects main-memory data; `MemData.flush` is a no-op.
Causes per row were not re-measured locally after the rebuild.

| test id | R# | oracle | base-red reason | wrong implementation it kills |
|---|---|---|---|---|
| propertiesAfterUpdates | R1 | disk twin: INFO DB lines (without SIZE, TIMESTAMP, INPUTDATE), all db:property-map keys, index:facets and INFO INDEX name/path | pin's MemData.flush is a no-op, so meta size, last id, name/path statistics and outdated value indexes are not refreshed as a disk flush refreshes them (inferred, first differing step not re-measured) | updates that never refresh meta data and statistics, or refresh them on every update even with AUTOFLUSH off |
| fullTextIndexLifecycle | R2 | disk twin: db:info ftindex, INFO DB, INFO INDEX FULLTEXT, ft:search, ft:tokens after each create/drop route | MemData.createIndex rejects FULLTEXT | index built only by CREATE DB; CREATE INDEX, db:optimize, OPTIMIZE or empty-database + ADD routes missing; second DROP INDEX behaving differently |
| fullTextIndexOptions | R3 | disk twin: ft:tokens, ft:search, contains text, wildcards, fuzzy, phrase, ft:mark over 2x2x2x2x2 index option combinations | no main-memory full-text index | an index that ignores language, stemming, case, diacritics or stop words when tokenizing |
| fullTextIndexIncludes | R3 | disk twin: tokens and searches for FTINCLUDE "", p, b,i with FTMIXED off/on | no main-memory full-text index | an index that ignores FTINCLUDE or FTMIXED |
| fullTextQueryOptions | R3 | disk twin: ft:search options (modes, ordered, distance, window, scope), selections (ftand, ftor, ftnot, not in, at start/end, entire content, occurs, weight), scores, ft:extract, ft:mark, ft:tokens prefix, thesaurus stored in a main-memory database | no main-memory full-text index | positions or scores missing from postings; prefix token lookup wrong; thesaurus read only from a disk database |
| fullTextIndexUpdates | R4 | disk twin: probe() after each document and node update, rename, put, delete, OPTIMIZE; UPDINDEX off and on | no main-memory full-text index | index not maintained on node updates, replaced documents or renamed paths; stale postings without UPDINDEX |
| fullTextIndexHistories | R4 | disk twin: searches every 10 of 40 random updates and after OPTIMIZE, 4 seeds x UPDINDEX, AUTOOPTIMIZE on even seeds | no main-memory full-text index | incremental updates or segment merges that drift from a fresh build |
| thesaurusIndexState | R5 | disk twin: INFO DB THESINDEX line, db:info thesindex, db:property thesindex through updates, OPTIMIZE, db:optimize, CREATE/DROP INDEX, OPTIMIZE ALL | CREATE INDEX FULLTEXT and OPTIMIZE ALL rejected in main memory | thesaurus index reported from the option instead of the database state, or not cleared or restored after updates and rebuilds |
| binaryResources | R6 | disk twin: BINARY PUT/GET, db:put-binary/get-binary, RENAME, db:rename, DELETE, db:delete, db:exists, 300 KB binary, EXPORT, trailing slashes | main-memory binaries rejected | binaries truncated or copied wrongly; directory rename or delete leaving entries; trailing-slash paths handled differently |
| rawResources | R6 | disk twin: ADD with PARSER raw, ADDRAW directory input, db:add of binary, value and raw file, raw directories added at existing paths | raw input rejected in main memory (NO_MAINMEM) | raw input or ADDRAW stored as documents or skipped; db:add of a binary or value refused |
| valueResources | R6 | disk twin: db:put-value of sequences, maps, arrays, empty sequence; replace; db:get-value map; db:delete and DELETE of values and directories | values rejected in main memory (DB_MAINMEM_X) | empty values or replaced values lost; directory delete missing value resources |
| resourceListings | R6 | disk twin: DIR, LIST, INFO DB counts, db:list, db:dir, db:list-details, db:exists, db:type, db:content-type, modification dates of resources and directories | binaries and values rejected in main memory | wrong sizes, types or content types in listings; directory dates not set on create, delete, move in/out; dates changed when only subdirectories change; emptied chains (any depth, deletion or move source, RENAME or db:rename, up to the root) not pruned, not dated, or still listed |
| resourceExport | R6, R9 | disk twin: EXPORT and db:export output files for documents and binaries | binaries rejected in main memory | export that skips main-memory binaries or writes them elsewhere |
| samePath | R7 | disk twin: resources() after document, binary and value written to one path, replace on/off, rename onto the path, delete; full-text probe and OPTIMIZE with UPDINDEX off and on | binaries and values rejected in main memory | a path holding only one resource kind; documents not removed from the full-text index when a binary replaces them |
| resourceErrors | R7 | disk twin: error codes and messages of get, put, add, rename and BINARY PUT on missing paths, directories, values, binaries, below a binary, duplicate updates | binaries and values rejected in main memory | generic parent-path errors instead of the disk error and message; renames onto existing paths accepted |
| optimizeAllRebuild | R8 | disk twin: db:node-id/db:node-pre of every node, index:element-names / attribute-names, facets, INFO INDEX, properties, resources, index lookups before and after OPTIMIZE ALL; options and stop words of the database; 3 random histories | OptimizeAll rejects main-memory data | rebuild that renumbers ids, keeps unused names, loses binaries or values, or takes options from the session instead of the database |
| optimizeAllErrors | R8, R7 | disk twin: OPTIMIZE ALL without a database, db:optimize with all structures while pinned by the query, OPTIMIZE ALL while another session has the database open | OptimizeAll rejects main-memory data | missing pin checks or a different error or message than the disk database |
| noFiles | R9 | Watch: no entry created in the database path or temporary directory; disk twin for the results; larger full-text index, nine routes that build new documents with MAINMEM off and a memory limit of 0, indexes built in parts then OPTIMIZE ALL | full-text index, binaries and OPTIMIZE ALL rejected in main memory | full-text build or merge that spills to temporary files; documents built in a disk instance once MAINMEM is off |

Pre-existing tests removed by test.patch (contract superseded, test-owned): `CommandTest.addBinaryMainMem` and
`DbModuleTest.addMainMem` asserted the old refusal of binaries and values in main memory (NO_MAINMEM, DB_MAINMEM_X),
which the description now reverses.

## Blind read (fresh subagent, description + clean repo only)
| item the reader would build / UNSURE point | action (sentence fixed / test dropped / accepted risk) |
|---|---|

## Crossing table (every clause x every named mode, run on the reference)
| clause | mode | reference result | ok? |
|---|---|---|---|

## Purpose (one sentence; every requirement must be needed by it)

A main-memory BaseX database accepts a full-text index, binary and value resources and OPTIMIZE ALL, and behaves in
every result, report and error exactly like the same database on disk, without writing any file of its own.

## Family sweeps (axis | siblings | mutant | survived? | step added)
| axis | sibling | mutant | survived current tests? | action |
|---|---|---|---|---|
| ancestor level (deletion) | 2 and 3 emptied levels | A one level, B date first parent only, C two levels | yes (all) | 3-level deletion `deep/s1/s2/s3/a.bin` + `deep` dated |
| kept grandparent | deletion empties 2 levels below `part/s1` | D date every ancestor | yes | `part/s1` dated, `part` kept |
| end of a move (source) | RENAME cmd, db:rename, 2 levels | E RENAME no cleanup, F db:rename no cleanup | yes (both) | `csrc` (RENAME) and `qsrc` (db:rename) dated |
| deletion of a directory | db:delete of `ddel/s1/s2` | G no cleanup after a directory delete | yes | `ddel` dated |
| emptied dirs in listings, up to the root | `solo/s1/s2/a.bin`, every chain | H/I (with dates wrong), H2 all emptied dirs listed, I2 root-level emptied dirs listed | yes (all four) | `db:dir` of "", deep, part, ddel, csrc, qsrc after the changes |

## Local review (mock | date | findings | decision)
| mock | date | finding | reproduced? | decision |
|---|---|---|---|---|
| TQ (listings + dates of resources) | 2026-12-09 | F1 resource dates across moves / OPTIMIZE ALL; F2 value-only directories (presence, date, pruning, kind precedence); F3 put into an existing dir, DELETE/RENAME cmd routes isolated, nested dir moves into an existing parent; F4 partial-segment paths in db:list/list-details/LIST/db:dir; F5 DIR with values and after changes; F6 value sizes masked; F7 db:add binary+value at one path. Non-blocking: F8 LIST width mask, F9 made vs kept route pin, F10 disk-only replace/trailing-slash details, F11 counts after changes | not yet | STOPPED: round 6 on this sentence, user decides whether to narrow |

## Local check rounds (round | fingerprint | failing gates/mocks | root cause | fix | result)

## Mutation gate
| id | family (A wrong / B correct-different / U accepted gap) | mutation | expected | observed (test that died) |
|---|---|---|---|---|
| A_one_level..I2_root_only (11) | A | MemFiles.discard / children variants (2026-12-09 sweep above) | killed | all 11 killed by resourceListings only; reference passes 18/18; probe of 19 emptying cases: reference = disk on all 148 steps |

## Known gaps (family U, priced levers ready)

## Solution map
| R# | public route | semantic owner | code | evidence |
|---|---|---|---|---|

## Predictions (write BEFORE every paid step)

Stop-loss rules (set 2026-12-09):
- Predicted Orion run length warns under 200K -> stop.
- Quick-check Orion solve under the bar -> abandon this idea.
- Orion 0/4 with all runs long -> limited extra runs only.

| date | step | prediction | actual | lesson |
|---|---|---|---|---|

## Runs
| run | agent | verdict | seq | compacted | failed tests | family | fair? |
|---|---|---|---|---|---|---|---|
| rd70y0w4 (+ re-eval rd70fhb6) | Orion | PASS_LEGITIMATE (old tests) | 240,632 | no | replay on 2026-12-09 tests: thesaurusIndexState, propertiesAfterUpdates, resourceListings, optimizeAllRebuild, optimizeAllErrors, noFiles | R8 OPTIMIZE ALL not implemented (OptimizeAll.java untouched), R1 nodes property after updates | yes, stated |
| rd716qww (+ rd724yj3) | Orion | FAIL_MISSED_REQUIREMENT | 377,442 | yes | + binaryResources (RENAME nd/), rawResources, resourceErrors (error message) | R8, R1, R6, R7 | yes |
| rd76z4ny (+ rd74n4t6) | Orion | FAIL_MISSED_REQUIREMENT | 431,710 | yes | 9 (as rd716qww) | R8, R1, R6, R7 | yes |
| rd7cdk5m (+ rd7ekg63) | Orion | FAIL_REGRESSION | 416,590 | yes | 7: R8 set + binaryResources, propertiesAfterUpdates (facets) | R8, R1, R6 | yes |
| rd7d2243 | Orion | FAIL_REGRESSION | 422,749 | yes | 6: R8 set + propertiesAfterUpdates | R8, R1 | yes |
| rd72gdfy (+ rd7bvsa1) | Vega | FAIL_MISSED_REQUIREMENT | 563,267 | no | 8: R8 set + rawResources, resourceErrors, directory dates | R8, R1, R6, R7 | yes |
| rd79p6af (+ rd723n56) | Vega | FAIL_MISSED_REQUIREMENT | 621,892 | no | 8 (as above) | R8, R1, R6, R7 | yes |
| rd73szk6 (+ rd77zajv) | Vega | FAIL_MISSED_REQUIREMENT | 636,729 | no | 8 (as above) | R8, R1, R6, R7 | yes |
| rd79sjw1 (+ rd7dr0da) | Vega | FAIL_MISSED_REQUIREMENT | 866,425 | no | 8 incl. thesaurusIndexState from step 3 | R5, R8, R1, R6, R7 | yes |

All 17 runs are stale. Replayed 2026-12-09 on the current tests (test files in run patches dropped, as the grader restored
them). Every failure traced to a stated sentence with a diagnostic copy of the test (all differing steps, drop error
not masking). Harness note: when OPTIMIZE ALL fails in main memory, the base command leaves the database pinned and
`run()`'s DROP DB then fails with "Database 'Sandbox' is opened by another process"; that message hides the real step
difference in the JUnit output (diagnosability / Trial QA risk, not changed).

## History (append-only: every upload fingerprint, what changed, what went stale)

- 2026-12-09: local files rebuilt from the site (challenge kh7e4v997jcrtam5zzazf6m04s8ka12z, v6.0 draft) after the
  local folder was deleted. Repo https://github.com/basexdb/basex (same repository as BaseXdb/basex, GitHub id 1374129)
  at 15d4e61884affecc68d60de0f88e4f627c9cb99d. meta.md, Dockerfile, test.patch and solution.patch are the site's bytes;
  Title.txt and Category.txt from task.json. TEST_HASH ef072f (from MainMemDatabaseef072fTest.java). Owner lists: 4
  test-owned, 62 solution-owned paths, no overlap. export_patches.sh on a clean tmpfs clone (the NTFS clone has
  core.filemode=false) reproduced test.patch (85021 bytes) and solution.patch (151711 bytes) byte for byte. site/sync.md:
  every file identical or same text. Upload fingerprint (fingerprint.py) 860e94874828a778. No content changed.
- 2026-12-09 (round after TQ fail, local only, NOT uploaded): test.patch resourceListings + emptied-chain steps (6
  chains: 3-level delete, kept grandparent, directory delete, RENAME and db:rename source ends, chain to the root; dates
  and db:dir listings). solution.patch, meta.md, Dockerfile unchanged. Exported from a Linux clone (repo core.filemode
  false); test.patch 85021 -> 86128 bytes. Local gates: D2/D3/D4 PASS. Kit fix: local_check.py S5 regex no longer
  treats `test-compile` as running tests; D5 ignores git object files owned by uid 1000 (read-only by design).
  TQ mock on the listings-and-dates sentence then found 7 more candidate axes: stopped for the user (round 6).
