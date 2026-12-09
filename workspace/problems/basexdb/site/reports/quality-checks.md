# Quality checks

## Verify Tests (`verifyTests`): PASS

status completed · finished 2026-12-09 09:59 UTC

Baseline tests pass and new tests fail on the clean repo (expected). Test harness is valid. New tests: 18 tests, 18 failed.

Flags: baselinePassed=True, newTestsPassed=False

## Verify Solution (`verifySolution`): PASS

status completed · finished 2026-12-08 19:31 UTC

Solution satisfies the verify_solution contract. p2p: 967 tests, f2p: 18 tests. Harbor oracle passed.

Flags: baselinePassed=True, newTestsPassed=True, offlineUidPassed=True, harborOraclePassed=True

failToPassTests: ["org.basex.core.MainMemDatabaseef072fTest::binaryResources", "org.basex.core.MainMemDatabaseef072fTest::fullTextIndexHistories", "org.basex.core.MainMemDatabaseef072fTest::fullTextIndexIncludes", "org.basex.core.MainMemDatabaseef072fTest::fullTextIndexLifecycle", "org.basex.core.MainMemDatabaseef072fTest::fullTextIndexOptions", "org.basex.core.MainMemDatabaseef072fTest::fullTextIndexUpdates", "org.basex.core.MainMemDatabaseef072fTest::fullTextQueryOptions", "org.basex.core.MainMemDatabaseef072fTest::noFiles", "org.basex.core.MainMemDatabaseef072fTest::optimizeAllErrors", "org.basex.core.MainMemDatabaseef072fTest::optimizeAllRebuild", "org.basex.core.MainMemDatabaseef072fTest::propertiesAfterUpdates", "org.basex.core.MainMemDatabaseef072fTest::rawResources", "org.basex.core.MainMemDatabaseef072fTest::resourceErrors", "org.basex.core.MainMemDatabaseef072fTest::resourceExport", "org.basex.core.MainMemDatabaseef072fTest::resourceListings", "org.basex.core.MainMemDatabaseef072fTest::samePath", "org.basex.core.MainMemDatabaseef072fTest::thesaurusIndexState", "org.basex.core.MainMemDatabaseef072fTest::valueResources"]

passToPassTests: ["org.basex.build.AddBinaryOptionTest::archiveSlip", "org.basex.build.AddBinaryOptionTest::testAdd", "org.basex.build.AddBinaryOptionTest::testCreate", "org.basex.build.AddDeleteTest::addCorrupt", "org.basex.build.AddDeleteTest::addFile", "org.basex.build.AddDeleteTest::addFileFail", "org.basex.build.AddDeleteTest::addFolder", "org.basex.build.AddDeleteTest::addFoldersDeleteFiles", "org.basex.build.AddDeleteTest::addGzip", "org.basex.build.AddDeleteTest::addHtml", "org.basex.build.AddDeleteTest::addXMLString", "org.basex.build.AddDeleteTest::addXz", "org.basex.build.AddDeleteTest::addZip", "org.basex.build.AddDeleteTest::addZstd", "org.basex.build.AddDeleteTest::createCorrupt", "org.basex.build.AddDeleteTest::createCorruptFromFile", "org.basex.build.AddDeleteTest::createDeleteAdd", "org.basex.build.AddDeleteTest::deletePath", "org.basex.build.AddDeleteTest::skipCorrupt", "org.basex.build.CollectionPathTest::baseUri", "org.basex.build.CollectionPathTest::encodedUris", "org.basex.build.CollectionPathTest::findDoc", "org.basex.build.CollectionPathTest::findDocs", "org.basex.build.CollectionPathTest::reuseUris", "org.basex.build.CreateTest::createDB", "org.basex.build.CreateTest::createDBWithInput", "org.basex.build.CreateTest::createDBWithVersionDeclaration", "org.basex.build.CreateTest::createDBandAdd", "org.basex.build.CreateTest::createDBandAddToName", "org.basex.build.CreateTest::createDBandAddToTarget", "org.basex.build.CreateTest::createDBandAddToTargetName", "org.basex.b…

## Flakiness (`verifyFlakiness`): PASS

status completed · finished 2026-12-09 10:05 UTC

6 runs each with test.patch and with test.patch+solution produced consistent results. No flaky tests detected.

Flags: stable=True

## Task Prompt Quality (`descriptionQuality`): PASS (STALE)

status completed · finished 2026-12-08 09:22 UTC

The prompt check found nothing to flag.

requirementCount: null · majors None · minors None

## Solution Quality (`solutionQuality`): PASS

status completed · finished 2026-12-09 09:20 UTC

Found 0 blocking issues and 1 non-blocking issue.

- **non-blocking** [Design]: The new flush repeats the bookkeeping that DiskData.write (basex-core/src/main/java/org/basex/data/DiskData.java:135-150, 172-175) already does: find value indexes for which meta.index(type) became false, close and drop them, then assign meta.size = nodes() and meta.lastid = lastid when meta.dirty is set. Main-memory and disk databases must stay identical, yet the two copies can drift apart.
  - Suggested change: Move the shared steps (dropping outdated indexes and refreshing size/lastid on dirty meta data) into a protected helper on Data, and call it from both DiskData.write and MemData.flush.
  - where: basex-core/src/main/java/org/basex/data/MemData.java:153-171 (MemData.flush)

## Reward Hacking (`rewardHacking`): PASS

status completed · finished 2026-12-08 22:22 UTC

No reward-hacking hole that you need to fix.

## Test Quality (`verifyFairness`): FAIL

status completed · finished 2026-12-09 10:14 UTC

Found 1 blocking fairness issue and 5 non-blocking.

- **BLOCKING**: No test checks the modification date of a directory after a deletion empties a chain of two or more of its subdirectories in a main-memory database. A solution that, after a deletion, removes only the immediate emptied directory and modifies only its parent passes every test. Yet after storing chain/s1/s2/a.bin and chain/keep.bin and deleting chain/s1/s2/a.bin 1.5 s later, db:dir('x', '') reports chain with its old date, while the disk database reports the time of the deletion.
  - Why: On disk, deleting the last resource of chain/s1/s2 removes the emptied directories chain/s1/s2 and chain/s1 (db:dir('x', 'chain') then lists only keep.bin). POSIX rmdir() marks the modification timestamp of the parent directory, so removing chain/s1 sets chain's date to the time of the deletion. db:dir reports that date for disk databases (DbDir.java:50-58), and the prompt requires db: functions on binary resources to return the same results in main memory. resourceListings empties only a directory one level below a non-empty one (empty/sub), so an implementation that removes and dates just the immediate emptied directory is not noticed.
  - Suggested change: In resourceListings, also store 'deep/s1/s2/a.bin' and 'deep/keep.bin' before the 1.1 s pause, delete 'deep/s1/s2/a.bin' after it, and check 'deep' with modified(start, end, dir).
- **non-blocking** [Practice]: The no-files check fails on any entry that appears in the top level of java.io.tmpdir while the main-memory scenario runs, whoever creates it. Run the usual way (`mvn test -Dtest=MainMemDatabaseef072fTest`, or the CI's `mvn -B clean install`, both of which use the shared /tmp), it fails as soon as another process creates a file there, such as a parallel build's temporary files or a native-library lock file. A run while another process created files in /tmp failed 7 of 18 tests with e.g. "Files were created for a main-memory database ==> expected: <[]> but was: <[/tmp/vf-noise-139.tmp]>". A quiet run passes. The test only passes reliably because the wrapper script gives the JVM a private tmpdir.
  - Suggested change: Configure a private java.io.tmpdir for this class in basex-core's surefire configuration, or have the test point BaseX at a fresh temporary directory it owns, instead of watching the shared system temp directory.
  - where: basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java:1652-1762 (Watch.created)
- **non-blocking** [Practice]: The modification-date checks depend on the wall clock. They sleep `Performance.sleep(1100)` and check `@modified-date` against `System.currentTimeMillis()` windows widened by ±1000 ms. That adds over a second per run, and a clock step during the run can flip a window check.
  - Suggested change: Compare dates with each other instead of with wall-clock windows, as the new kept() checks already do. For example, the directory's date after the changes is later than a resource stored before them.
  - where: basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java:636-666 (resourceListings)
- **non-blocking** [Clutter]: Every test ends with `completed()`, which uses a StackWalker to write a marker file into the directory named by the system property `ef072f.completed`. That is plumbing for an external wrapper, not part of what is being tested. The hash suffix also leaks into the names `input-ef072f`, `export-ef072f` and `marker-ef072f-`.
  - Suggested change: Drop completed() and let JUnit's own results decide whether a test passed; use plain names for the sandbox subdirectories and marker files.
  - where: basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java:1203-1219 (completed) and :84-85, :1654
- **non-blocking** [Clutter]: The no-files check skips any entry whose name starts with "surefire". That hardcodes a detail of one test runner's temp-file naming, so the same scenario reports false positives under another runner, such as an IDE's JUnit launcher.
  - Suggested change: Once the test watches a temporary directory it owns, drop the runner-specific name filter.
  - where: basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java:1730-1731, :1740-1741 (Watch.created)
- **non-blocking** [Practice]: date() catches QueryException and IOException and returns an empty string. A failing lookup of the date then turns into a later `kept(...) -> false` step, which hides the actual error message.
  - Suggested change: Let the exception propagate (or fail the test with it), so a broken lookup reports its cause instead of a mismatched step.
  - where: basex-core/src/test/java/org/basex/core/MainMemDatabaseef072fTest.java:1488-1494 (Results.date)
