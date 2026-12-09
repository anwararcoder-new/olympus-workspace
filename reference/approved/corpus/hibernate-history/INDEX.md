# INDEX: the full raw history of one accepted task, one folder per version

Top: TIMELINE.csv (674 events), RUNS.csv (136 run rows), VERSIONS.md (one block per version, lessons L01 to L25 inline), notes/ (the six pages of release task-history-20261124).
Each vNN/ folder: saved-fields/ (description.md, Dockerfile, test.patch, solution.patch, test.sh = the version's last saved fields; all-saves/ = every save read back on it, oldest first; SOURCES.txt = which lane file and ledger line each came from), verdicts/ (the check verdict files pressed on it), runs/<batch>/<run>/ (trajectory.json.gz, solution-patch.patch, test-log.txt, eval-result.json, platform.json, and the junit reports where saved).
Versions with no save of their own (v8 = byte copy of v7, v9 = v7 plus one test comment line whose exact patch is not kept in the lane, v10 = unedited copy of v7, v13 = copy of v12) carry the fields they were copied with.
26 of the 136 runs have no folder: they died on the platform side before any artifact was saved.

| version | saves | verdicts | runs | run files | TIMELINE rows | lessons |
|---|---|---|---|---|---|---|
| v01 | 15 | 31 | 10 | 56 | E0002 to E0124 (65) | L01 |
| v02 | 9 | 15 | 4 | 25 | E0063 to E0097 (35) | L02 |
| v03 | 14 | 28 | 8 | 41 | E0098 to E0168 (67) | - |
| v04 | 10 | 19 | 4 | 21 | E0169 to E0217 (49) | L03 L04 |
| v05 | 12 | 16 | 8 | 36 | E0218 to E0284 (43) | L05 L06 L07 |
| v06 | 6 | 9 | 13 | 67 | E0259 to E0311 (36) | L08 |
| v07 | 5 | 7 | 10 | 53 | E0290 to E0333 (33) | L09 L10 L11 |
| v08 | 0 | 0 | 3 | 16 | E0325 to E0343 (10) | L25 |
| v09 | 0 | 0 | 0 | 0 | E0327 to E0327 (1) | - |
| v10 | 0 | 4 | 5 | 29 | E0329 to E0358 (18) | L12 |
| v11 | 9 | 20 | 0 | 0 | E0359 to E0393 (35) | L13 L14 |
| v12 | 7 | 18 | 0 | 0 | E0394 to E0427 (34) | - |
| v13 | 0 | 0 | 11 | 59 | E0428 to E0443 (16) | L15 |
| v14 | 8 | 53 | 8 | 57 | E0444 to E0536 (93) | L16 L17 |
| v15 | 6 | 7 | 8 | 41 | E0537 to E0558 (22) | L18 L19 |
| v16 | 6 | 9 | 8 | 41 | E0559 to E0586 (28) | L20 L21 |
| v17 | 15 | 37 | 10 | 53 | E0587 to E0674 (88) | L22 L23 L24 |
