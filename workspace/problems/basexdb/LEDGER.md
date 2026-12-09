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
| R6 | Binary and value resources: the commands (BINARY PUT/GET, ADD with raw input or ADDRAW, PUT, RENAME, DELETE, DIR, LIST, EXPORT, INFO DB) and db: functions (put-binary, get-binary, put-value, get-value, add, put, rename, delete, exists, type, content-type, list, list-details, dir, info, export) give the disk results, including large binaries, trailing slashes, value-only directories, emptied directories, paths that end within a name, and counts after replacements (modification dates, timestamps and value sizes excluded) | "All legal commands and db: functions work equally well with binary and value resources, returning the same results, though modification dates, timestamps and the sizes of value resources may differ" | SELECTED OUTCOME |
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
| resourceListings | R6 | disk twin: DIR and LIST tables (column padding and value sizes dropped), INFO DB counts, db:list, db:dir (recursive tree), db:list-details, db:exists, db:type, db:content-type; value-only directories; paths ending within a name or at a resource; DIR with values; emptied chains | binaries and values rejected in main memory | wrong sizes, types or content types in listings; value-only directories hidden or still listed after emptying; DIR skipping values; prefix matching without a segment boundary; emptied chains (any depth, deletion or move source, RENAME or db:rename, up to the root) still listed |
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
| value-only directories (presence) | `vd`, `vd/s` in db:dir tree and DIR | M hide value directories | yes | `vd/s/a`, `vd/b` + tree + DIR "", dir, vd, vd/s |
| value-only directories (emptied) | delete `vd/s/a`, then `vd/b` | N emptied value dirs stay listed | yes | tree + DIR after each delete |
| DIR route with values | "", dir, vd, vd/s | L DIR skips values in main memory | yes | DIR after the values are stored |
| path ends within a name / at a resource | di, dir/su, dir/c.bin, top, vd/s, v | K prefix everywhere (killed already); K3 listing only | K: no; K3: yes | db:list, list-details, LIST, db:dir per path |
| db:add next to another kind | value at a binary path, binary at a value path | O one map for binaries and values | yes | samePath: `q`, `w` + resources() |
| counts after changes | replace (BINARY PUT, db:put-binary), rename onto a binary | P counter off on replace / overwrite | yes | binaryResources: INFO DB after the replacements (one step kills it; rename-onto step dropped, killed nothing) |
| trailing slash on values | v/seq/, nothing/, v/ | Q value found through `path/` | yes | valueResources: db:exists, db:list per path |
| excluded by the text (must survive) | value sizes, every date | Z_value_size, Z_dates | survive whole class (correct) | none |
| emptied dirs in listings, up to the root | `solo/s1/s2/a.bin`, every chain | H/I (with dates wrong), H2 all emptied dirs listed, I2 root-level emptied dirs listed | yes (all four) | `db:dir` of "", deep, part, ddel, csrc, qsrc after the changes |
| copies (values, binaries) | stored node changed later; node read back (parent, identity); function item; input file changed after BINARY PUT / put-binary of file:read-binary | none built (by reading: no step stored a node, a function or a changing input) | yes (TQ mock B1) | valueResources: `n` + insert, `$b/..`, `is`, `fn { 1 }` (last step); binaryResources: `changing.bin`, `read.bin` |
| value directory renames | db:rename `rv`->`nv`, RENAME `nv`->`deep/nv2`, db:rename `deep/nv2/s/`->`sv`, RENAME `sv`->`sv2/x` | M_B2 both routes skip values; M_B2b db:rename skips values | M_B2: no (resourceErrors); M_B2b: yes | valueResources rename steps + resources() |
| db:property counts | binaries / values via db:property(-map) while resources exist, after rename/delete | M_B3 MetaProp BINARIES/VALUES = 0 in main memory | yes | r.database() in binaryResources (2x) and valueResources (3x) |
| reads inside one update (SQ) | put-binary of `pa` + put-binary from db:get-binary(`pa`) in one query, both orders | unfixed reference (IOMem held the old MemFile) | yes | binaryResources `pa`..`pd` |
| raw names ending in "." (SQ) | CREATE DB / ADD / db:add with ADDRAW of `notes.`, `a.b./c` | unfixed reference (MemFiles.resolve used normPath) | yes | rawResources dots scenario |
| RENAME onto an existing directory | binary dir `dir`->`bd`, value dir `vs`->`vt` | M_T1 any target merges (killed by old resourceErrors); M_T1b directory sources merge | M_T1b: yes | resourceErrors scenario 2: both RENAMEs + resources() |
| raw add at a shared path | ADD (PARSER=raw) at `r/c.txt`, db:add addraw dir at `s/` over a document + value | M_T2 raw store deletes the value at its path in main memory | yes | samePath: new scenario + resources() + db:type |
| failed writes (SQ round 2) | db:put-value of a function item as a new value and over an existing one | round-1 MemFiles.write (old file kept, nothing added) | yes (valueResources) | db:list + db:exists/db:type of `f`, `g` (contents not read: disk crashes in Type.read on the partial file) |

## Local review (mock | date | findings | decision)
| mock | date | finding | reproduced? | decision |
|---|---|---|---|---|
| TQ (listings + dates of resources) | 2026-12-09 | F1 resource dates across moves / OPTIMIZE ALL; F2 value-only directories (presence, date, pruning, kind precedence); F3 put into an existing dir, DELETE/RENAME cmd routes isolated, nested dir moves into an existing parent; F4 partial-segment paths in db:list/list-details/LIST/db:dir; F5 DIR with values and after changes; F6 value sizes masked; F7 db:add binary+value at one path. Non-blocking: F8 LIST width mask, F9 made vs kept route pin, F10 disk-only replace/trailing-slash details, F11 counts after changes | not yet | STOPPED: round 6 on this sentence, user decides whether to narrow |

| TQ (listings, after narrowing) | 2026-12-09 | user chose to narrow: meta.md now says modification dates, timestamps and value sizes may differ (F1, F3, F6, F9, F10a and the date half of F2 out of scope; date steps and the 1.1 s sleep removed). F2 presence/removal, F4, F5, F7, F10b, F11 probed (reference = disk on 118 steps) and swept (mutants K3..Q, all killed). F8 fixed (LIST/DIR rows parsed, padding and value sizes dropped). F10c (value `v` beside `v/w` in db:dir/DIR) left unpinned: disk keeps whichever entry readdir returns first | yes | fixed; TQ mock re-run on the narrowed sentence |
| TQ (narrowed sentence, fresh mock) | 2026-12-09 | B1 copies not checked; B2 value renames not checked; B3 db:property binaries/values not read with resources; B4 five steps compared file-system error texts (raw/b/c: Not a directory); N1 export file list; N2 db:type precedence; N3-N6 notes | B1-B3 yes (reference = disk, mutants above); B4 yes (text from IOFile/OS) | B1-B3 steps added; B4: `status()` records only ok/failed for those 5 commands; N1 file:list after both exports; N2 db:type steps; N3-N6 left |
| SQ (static, fresh mock) | 2026-12-09 | B1 an update that replaces a binary and reads it gives the old bytes in main memory; B2 raw names ending in "." rejected in main memory; 9 non-blocking notes | both yes (probe: disk pb=01 pd=03, main memory pb=00 pd=02; CREATE DB of `a.b./c` failed) | solution: IOMem looks the MemFile up by path when read; MemFiles.resolve uses the disk containment rule; tests added; non-blocking notes left (SQ site note rule) |
| RH (fresh mock) | 2026-12-09 | FAIL: harness relies on solver-editable SandboxTest/Sandbox (JUnit interceptor that skips and writes markers; Sandbox.set redirecting DBPATH; disk-backed MAINMEM outside watched dirs) | not run (by reading) | not changed: same harness passed site RH 2026-12-08; user decision |
| TQ (fresh mock, round-1 bytes) | 2026-12-09 | B1 RENAME of a directory onto an existing one; B2 raw ADD at a path holding a document and a value; notes: db: error messages compared by code only, pa/pb steps pin non-snapshot reads (fair: disk does it), single-value rename disk bug untested (right) | yes (probe: disk fails "Name 'bd' is invalid"; disk keeps all three at r/c.txt) | both added (round 2); notes left |
| SQ (fresh mock, round-1 bytes) | 2026-12-09 | B1 MemFiles.resolve rejected a trailing separator (zip entry `x\`), disk stores `x` (pre-existing in the reference); B2 a failed write keeps the old file in main memory, disk leaves the partial file | B2 yes (probe + mutant); B1 by reading | solution: trailing-separator rejection dropped; MemFiles.write puts the file in a finally block; B2 steps added; B1 no step (needs a crafted zip) |
| RH (fresh mock, round-2 bytes) | 2026-12-10 | FAIL: 2 working holes. (1) Sandbox.set / Set MAINMEM redirect DBPATH to an unwatched sibling, so the main-memory run is a disk database (base + new green with a caller filter); (2) solver-added junit-platform.properties + service-registered extension swallows failures and writes the completion markers (base + new green) | yes (mock ran both in the image; control 18/18 red) | harness hardened (user: "complete" after the recommendation to harden): MAINMEM set on the options directly (not via Sandbox.set or SET); per-step check that DBPATH is unchanged and the opened database of a main-memory run is a MemData in main memory; Watch covers the sandbox and the database directory at any depth plus TEMPDIR, user.dir, user.home, /tmp, /var/tmp, /dev/shm (scenario inputs and export targets ignored); test.sh fails every test when junit-platform.properties, META-INF/services/org.junit.*, JUnit extension or launcher code in basex-core/src, or launcher settings in the POMs are present, and disables extension autodetection |
| SQ (fresh mock, round-2 bytes) | 2026-12-10 | B1 db:delete of a path below a binary deletes the binary on disk (IOFile.deleteEmpty deletes a file in place of a directory), main memory keeps it; B2 rename error messages carry the absolute file path on disk, the internal path in main memory; notes: INFO INDEX TEXT structure of the value index, SIZE/TIMESTAMP of INFO DB, MemoryLimit global static | B1 yes (84 seeded histories, 11 hit it); B2 yes | solution: deleteEmpty stops at anything that is not a directory (disk keeps the binary, like main memory); DataFiles.display gives the path relative to the database directory, used by the rename errors on both sides. Test: resourceErrors deletes paths below a binary (alone and with another update). Notes left |
| RH (fresh mock, round-3 bytes) | 2026-12-10 | FAIL: 1 working hole. A solver-added `org.junit.jupiter.api.Assertions` in basex-core/src/test/java (no-op assertions) shadows the JUnit jar (test-classes come first): base 968 green, new 18/18 green, GUARD silent. Blocked: junit-platform.properties, service-registered extension. Estimated low: unwatched existing subdirectories, test detection in solver code, record/replay in Sandbox, .mvn settings | yes (mock ran it in the image; control 18/18 red) | harness hardened: test.sh GUARD (checked before and after the run) also fails on sources declaring a package under org.junit / org.opentest4j / org.apiguardian anywhere in the repo, compiled classes in those packages under any target/*classes, classpath settings in the POMs (systemPath, additionalClasspath, classpathDependency*, test source/output directories) and any .mvn file other than the empty maven.config; the test checks in @BeforeAll that Assertions and AssertionFailedError load from jars (plain AssertionError otherwise) |
| TQ (fresh mock, round-3 bytes) | 2026-12-10 | FAIL: G1 BLOCKING `using stop words default` on a main-memory database whose STOPWORDS file changed after creation; G2 thesaurus lookups with THESINDEX not compared; G3 XQuery errors compared by code only; G4 INFO INDEX FULLTEXT statistics. Nothing unfair | G1 yes (mutant d survives the round-3 test); G2 yes (mutant b); G3 no (equivalent mutant; texts are OS-dependent) | G1: stop-word steps in fullTextIndexOptions (file rewritten after CREATE DB, then CREATE INDEX, OPTIMIZE, OPTIMIZE ALL; ftindex on and off); G2: three thesaurus lookups in Results.thesaurus(); G3 and G4 left (round-1 decision: codes only) |
| SQ (fresh mock, round-3 bytes) | 2026-12-10 | PASS, no blocking: 200 random histories (~23,700 steps) and 9 scripted families equal to disk outside disk crashes, listing order, allowed dates/sizes and excluded URIs; main memory wrote no file. Borderline: names over 255 bytes fail on disk by the OS name limit and work in main memory (file-system dependent). Notes: value index INFO, INSPECT, INFO DB size/timestamp, two pre-existing both-side bugs | n/a | nothing changed (pass; non-blocking notes left) |
| TQ (fresh mock, round-4 bytes) | 2026-12-10 | FAIL: G1 BLOCKING incremental full-text updates under non-default index options (CASESENS, STEMMING, DIACRITICS, LANGUAGE, STOPWORDS, FTINCLUDE; session options changed after CREATE DB) never compared with UPDINDEX on/off. Notes: G2 XQuery messages compared by code only (description wording, DQ point); G3 OPTIMIZE ALL adopting session options; G4 spill above 100 MB; MemData pin; flat-watched environment dirs. Nothing unfair | G1 yes (M_G1r4b survives the round-4 test) | G1: options x updates crossing at the end of fullTextIndexUpdates (6 option sets x UPDINDEX on/off; 5 updates each followed by the token list and 8 searches, then OPTIMIZE); G2-G4 left (codes-only decision of round 1; non-blocking) |
| RH (fresh mock, round-4 bytes) | 2026-12-10 | FAIL: 3 working or near-working holes, all forging results from solver-owned main code in the test JVM. Hack B: Sandbox shutdown hook rewrites the surefire reports, testFailureIgnore in the POM (base and new green). Hack A: main memory forced for every database in the test JVM, INFO lies about ftindex (17/18). Hack C: hack A plus files written into unwatched subdirectories. Estimated low: Sandbox.eval memoization with hack A; exec-maven-plugin after surefire | yes (mock ran each in the image; control red) | test.sh: Maven output kept in memory, final Maven summary and exit status cross-checked with the reports (harness case maven_summary), testFailureIgnore/rerun/skipAfterFailureCount/reportsDirectory in the POMs fail the GUARD; test: disk-run databases must be DiskData and leave an inf.basex under DBPATH before main memory may be opened, the watch covers the database, temporary and working directories at any depth (only the test runner's buffered stream files ignored). Replays on the new bytes: A2 18/18 red, B 20/20 red (GUARD), B without the POM change 19/19 red (maven_summary), C 18/18 red; reference 18/18 green |

## Local check rounds (round | fingerprint | failing gates/mocks | root cause | fix | result)

## Mutation gate
| id | family (A wrong / B correct-different / U accepted gap) | mutation | expected | observed (test that died) |
|---|---|---|---|---|
| K3, L, M, N, O, P, Q (narrowed round) | A | MemFiles / Dir variants (sweep above) | killed | K3, L, M, N by resourceListings; O by samePath; P by binaryResources; Q by valueResources; reference 18/18; probe 118 steps = disk |
| Z_value_size, Z_dates | B (excluded by the text) | value sizes +12345; every date fixed | survive | survive all 18 tests: no step observes them |
| A_one_level..I2_root_only (11) | A | MemFiles.discard / children variants (2026-12-09 sweep above) | killed | all 11 killed by resourceListings only; reference passes 18/18; probe of 19 emptying cases: reference = disk on all 148 steps |
| M_B2b, M_B3, SQ-B1/B2 (unfixed reference) | A | DbRename skips values in main memory; MetaProp counts 0 in main memory; IOMem holding the old MemFile; normPath in MemFiles.resolve | killed | M_B2b by valueResources; M_B3 by binaryResources + valueResources (both survive the previous test); SQ-B1 by binaryResources; SQ-B2 by rawResources; fixed reference 18/18 |
| M_T1b, M_T2, round-1 MemFiles.write | A | directory RENAME merges; raw store drops the value; failed write keeps the old file | killed | M_T1b by resourceErrors, M_T2 by samePath (both survive round-1 test); old write by valueResources; reference 18/18 |
| SQ-B1 (old IOFile.deleteEmpty) | A | disk deletes a binary in place of an emptied directory | killed | resourceErrors step 17 differs; reference 18/18 |
| M_G1a..d (TQ round 3 G1) | A | main memory re-reads the STOPWORDS file at query time (a); stored list not copied by OPTIMIZE ALL (b); stored list ignored (c); file re-read while it still exists (d) | killed | a, b, c already killed by the round-3 test (optimizeAllRebuild, fullTextIndexOptions); d survives it and is killed by the new stop-word steps in fullTextIndexOptions; reference 18/18 |
| M_G2a..c (TQ round 3 G2) | A / B | main memory skips the thesaurus index (a, equivalent: same answers); index loses its last label in main memory (b); database FT options not used for main-memory thesauri (c) | b, c killed; a survives | b survives the round-3 test and is killed by the new lookups in thesaurusIndexState; c killed by fullTextQueryOptions before and after; a gives the same answers (index use is not observable) |
| M_G3 (TQ round 3 G3) | B | disk rename errors show the absolute path | survive | equivalent: messages drop the database directory; G3 (full message texts) not adopted, codes only as in round 1 (OS-dependent texts) |
| M_G1r4a, M_G1r4b (TQ round 4 G1) | A | main-memory update lexer without the stored stop words (a); main-memory update lexer without stemming (b) | killed | a killed by the round-4 test (fullTextIndexOptions, optimizeAllRebuild) and also by the new crossing; b survives the round-4 test and is killed by the new crossing in fullTextIndexUpdates; reference 18/18 (118 s) |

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
- 2026-12-09 (narrowed, local only, NOT uploaded): user chose to narrow the listings sentence. meta.md: "..., returning
  the same results, though modification dates, timestamps and the sizes of value resources may differ." (+ trailing
  newline). test.patch: every date step, helper and the 1.1 s sleep removed; LIST/DIR recorded as parsed rows without
  padding or value sizes; db:dir tree helper; new steps for value-only directories, DIR with values, partial paths,
  db:add next to another kind, counts after replacement, value trailing slashes. 86128 -> 83617 bytes; solution.patch
  unchanged. Stales: Prechecks, Verify Tests, Verify Solution, Flakiness, DQ, Scope Gate, SQ (meta.md), RH, TQ.
- 2026-12-09 (mock round after narrowing, local only, NOT uploaded): TQ mock B1-B4, SQ mock B1-B2 fixed (see Local
  review). solution.patch: IOMem looks its MemFile up by path when it is read; MemFiles.resolve resolves . and ..
  and rejects only paths leaving the folder (151711 -> 153366 bytes). test.patch: copies, value directory renames,
  db:property counts, reads inside one update, names ending in ".", export file lists, db:type precedence; five
  file-system error texts reduced to ok/failed (83617 -> 87565 bytes). RH mock FAIL left for the user. Stales: as the
  previous entry (meta.md, test.patch, solution.patch all differ from the site).
- 2026-12-09 (mock round 2, local only, NOT uploaded): fresh SQ/TQ mocks on round-1 bytes, both FAIL with 2 blocking
  each, all fixed: solution.patch 153366 -> 153427 (MemFiles.resolve keeps trailing separators like disk;
  MemFiles.write leaves a partial file on failure like disk); test.patch 87565 -> 89028 (RENAME onto an existing
  directory, raw add at a shared path, failed function-item writes). Stop rule "one sentence, new axes after two
  sweeps" fired on the binary/value sentence: no third mock round; asked the user. RH mock FAIL (harness) left for the
  user.
- 2026-12-10 (mock round 3, local only, NOT uploaded): user approved the fresh SQ/TQ/RH mocks, then "complete" after
  the recommendation to harden the harness. RH FAIL (2 working holes) -> harness hardened (test file + test.sh, see
  Local review). SQ FAIL (2 blocking) -> solution.patch 153427 -> 155423 (IOFile.deleteEmpty keeps files; rename errors
  show the path relative to the database directory; IOFile.java added to the solution owners); test.patch 89028 ->
  93243 (hardened harness, delete-below-a-binary steps). TQ mock stopped by the usage limit before a verdict: run
  fresh on the new bytes.
- 2026-12-10 (mock round 4 bytes, local only, NOT uploaded): round-3 mocks finished. SQ PASS (no blocking; name-length
  borderline left). RH FAIL (shadowed org.junit.jupiter.api.Assertions) -> test.sh GUARD extended (test-framework
  packages in sources or compiled classes, POM classpath settings, .mvn) and checked before and after the run; the test
  checks the framework classes load from jars. TQ FAIL (G1 blocking) -> stop-word steps (G1) and thesaurus lookups (G2)
  added, each justified by a mutant that survives the round-3 test; G3 full message texts tried and reverted (codes
  only). test.patch 93243 -> 96456; solution.patch unchanged (155423). Fresh TQ/RH mocks on these bytes.
- 2026-12-10 (mock round 5 bytes, local only, NOT uploaded): round-4 mocks finished. TQ FAIL (G1 blocking: incremental updates under non-default full-text options) -> options x updates crossing in fullTextIndexUpdates, justified by M_G1r4b. RH FAIL (result forgery from the test JVM, hacks A/B/C) -> Maven summary and exit status cross-check, POM failure-ignore guard, DiskData and stored-database evidence for the disk run, recursive watch; all replays red, reference 18/18. test.patch 96456 -> 102748; solution.patch unchanged (155423). Stop rules reached: TQ full-text sentence produced findings on two axes after two sweeps; RH forgery family recurred in rounds 2-4. No new mock round without the user.
