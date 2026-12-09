# Approved Olympus descriptions (post 2026-11-17, 256K rule)

Calibration only. Never copy wording or ideas. Read for VOICE, LENGTH, DENSITY and how interface names are introduced.

| # | Problem | Lang | Words | Sentences |
|---|---|---|---|---|
| 1 | Drop old revisions and give their space back | jvm | 327 | 16 |
| 2 | MontFerret__ferret__kh72q4t1anyrpbt6wnd094znp58hs95d | go | 283 | 17 |
| 3 | MontFerret__ferret__kh75kh0d5qas5n9gk1nmtgv35n8hadg9 | go | 269 | 15 |
| 4 | MontFerret__ferret__kh7ft2hazjgp61rgsxrcn6rv898hd6kw | go | 298 | 13 |
| 5 | Protect and repair video with FlexFEC | rust | 293 | 15 |
| 6 | change-resource-versioning | jvm | 218 | 9 |
| 7 | egglog-schedule-forks | rust | 200 | 10 |
| 8 | fe-range-patterns | rust | 245 | 11 |
| 9 | ferret-Keep only the rows LIMIT can read | go | 262 | 14 |
| 10 | geode_move_to_disk_store | jvm | 248 | 15 |
| 11 | ladybug-single-direction-rels | cpp | 283 | 11 |
| 12 | prql__prql__kh722w8mfxn279f2wwpghge2g18hqbqa | rust | 225 | 7 |
| 13 | resource_fork | jvm | 326 | 12 |
| 14 | rhai-artifact-modules | rust | 309 | 9 |
| 15 | sirixdb__sirix__kh7f0ctr4gz27tf40733tsqze58jr3j9 | jvm | 210 | 10 |
| 16 | teavm | jvm | 334 | 16 |

---

## 1. Drop old revisions and give their space back

**Base image:** jvm · **Words:** 327

Since a resource retains all of its previous revisions it can only become larger over time if frequently updated. Allowing users to delete these old revisions and reclaim their space on disk.

`Database.dropRevisionsBefore(String resourceName, int revision)` will drop all revisions of the specified resource prior to the `revision`, revision 0 included, and return the Database it was called on. A `revision` less than 1 or greater than the last revision will throw an `IllegalArgumentException`, and one less than or equal to the oldest available revision will have no effect. Calling this while the resource is open in a session will throw an `IllegalStateException` and have no effect.

Nothing that only the deleted revisions held will remain. So dropping all but one of many will result in your resource taking up at least 3 times less disk space than it used to. With many revisions stored, Incremental and Sliding-Snapshot Versioning will still let your resource take up less disk space than Full Versioning would.

The remaining revisions will stay exactly the same and you can keep working with your resource just like before. All information will be accessible, including the changes made in the oldest one even if they were never stored, and your node keys and hashes will not change. Serializing all of its revisions writes the remaining ones as it would for a resource that only ever had those.

Once a revision is dropped you can not access it. Trying to open it either by revision or passing in any Instant before the oldest revision, `Instant.MIN` included, will throw an `IllegalArgumentException`. The oldest revision becomes the first one: all histories for the resource and its items start there, and the resource counts as created when it was committed.

This applies to Json and Xml resources stored with FILE_CHANNEL or MEMORY_MAPPED that use all types of versioning. It does not apply to resources with any indexes besides path, CAS and name, or to resources with temporal aggregates.

---

## 2. MontFerret__ferret__kh72q4t1anyrpbt6wnd094znp58hs95d

**Title:** Replace a function while the debugger is paused

**Base image:** go · **Words:** 283

We want to be able to add `ReplaceFunction(ctx context.Context, name string, source string) error` to `debugger.Session`. This will allow us to replace the source code for a query function while we are stopped. By passing `name` we will lookup the function similar to how a call written on the line we're stopped on would find it. Then we can pass a string to the `source` param that is a full declaration for that function with the same arity. Ex. `FUNC f(x) { RETURN x + 1 }` or `FUNC f(x) => x + 1`.

This source code should act as if it was declared where ever the original declaration is. It can hold anything a function body can hold. We can access variables, @params and functions that may not have been used in the original source code. As well as set values to VAR's. 

All calls made after using this method will use the new source. Current calls on stack will complete as they did before and we should stay stopped with the same frames and local vars.

We should be able to step into this code just like we would any other function. Line numbers will refer to the line number in the source param starting at 1.

This should only effect the session that you called this method on. All other sessions running the same plan and future runs will use the original source code.

Should return an error and not change anything if the session is not stopped on a line or the query function cannot be looked up or the source code is not a valid replacement declaration for the function that could run where the original declaration is.

---

## 3. MontFerret__ferret__kh75kh0d5qas5n9gk1nmtgv35n8hadg9

**Title:** Call functions while the debugger is paused

**Base image:** go · **Words:** 269

Currently `EvaluateFrame` for a debugging session does not allow expressions that invoke a function, so you cannot invoke a function during a debug session. I want to add a new method to `debugger.Session`: `Invoke(ctx context.Context, frame int, expression string) (debugger.Value, error)`.

It should be similar to `EvaluateFrame`, but you are able to invoke functions: both the functions that you declare in your query with FUNC and host functions (e.g. stdlib functions).

The function that you invoke should act as if the query itself invoked it at the point where that frame is paused. All the outside variables should be accessible from within the function with the value they currently hold. Any variable that is changed by the invoked function will remain changed, and the query will see those changes once it's resumed.

A breakpoint inside a function that you invoked with this method will not stop it. If the invoked function returns an error, Invoke will return that error. Any side effects that happened before that error will stay.

After Invoke returns you will be left at the same debug point as before, with the same frames.

If the session is not in a paused state, the frame you are trying to invoke the function on is not valid, or you are paused on an error, you will get an error returned. Same if the expression is calling a function that could not be called at that point in the query (e.g. you are calling a function that was defined inside another function from outside of that function). In these cases nothing runs and there are no side effects.

---

## 4. MontFerret__ferret__kh7ft2hazjgp61rgsxrcn6rv898hd6kw

**Title:** Mock a function while the debugger is paused

**Base image:** go · **Words:** 298

Sometimes you want to stub out a function when debugging a query. It would be nice to have a new method on `debugger.Session` that allows you to do that: `MockFunction(ctx context.Context, frame int, name string, expression string) error`.

`name` is a FUNC in your query, found the same way the query would find it if it were calling `name` from that frame. After MockFunction succeeds for a FUNC, all subsequent calls to that FUNC will not execute the FUNC's body. Instead, the expression will be evaluated like EvaluateFrame evaluates expressions, as if you put `RETURN <expression>` at the top of the FUNC's body, and its value will be returned from the call. This means it has access to the FUNC's params as they were passed to that call, and to any other variables accessible from within the FUNC, with the values they have when the call happens. If evaluating the expression errors, then that call will error the same way it would if the body of the FUNC had errored.

Any calls that are already executing will complete as normal. Calling MockFunction again on the same FUNC will overwrite the expression. An empty string can be used to unmock a FUNC.

It will return an error and make no changes if the session is not paused, the session is paused at a runtime error, the given frame does not exist, the FUNC cannot be called from that frame, or the expression would not be valid for EvaluateFrame or uses any names not accessible in the FUNC. It won't wait for a running query to stop. A variable is not accessible in the FUNC if it is declared after the FUNC, or if it is declared before the FUNC but after a call of the FUNC in the query.

---

## 5. Protect and repair video with FlexFEC

**Title:** Protect and repair video with FlexFEC (RFC 8627)

**Base image:** rust · **Words:** 293

A retransmission requires at least one round trip, which is often too long for real-time video. str0m will therefore implement FlexFEC (RFC 8627), both to protect the video it sends and to recover lost packets of the video it receives.

It will be disabled unless `CodecConfig::enable_flexfec(true)` is called. If enabled, str0m will offer it on all video m-lines, and it will accept it when the other side offers it. If it is agreed for an m-line, every video stream sent on that m-line will be protected by its own repair stream. Each video stream and its repair stream will appear together in an FEC-FR group in the SDP. For the Direct API, the repair stream for a given send stream can be set with `StreamTx::set_fec_ssrc(Some(ssrc))`. As there is no SDP there, FlexFEC is assumed to be agreed whenever it is enabled.

All repair packets sent by str0m will use the flexible mask. Each one will include the SSRC of the stream it repairs as a CSRC. If any single packet of a video frame is lost, it can then be recovered from the remaining packets of that frame and the repair packets sent for that frame.

str0m will reconstruct every lost packet for which the repair packets it has received give it enough information. That holds for every repair packet layout RFC 8627 allows, and for repair packets that cover several streams.

Once reconstructed, a packet will be identical to the one that was lost and will be handled like any received packet, apart from never being counted as a packet that actually arrived over the network. Repair packets will never be treated as media, and str0m will receive and send RTCP for each repair stream as it does for any other stream.

---

## 6. change-resource-versioning

**Base image:** jvm · **Words:** 218

Right now the versioning approach and the number of revisions to restore are picked when you create a resource and you can't change them later.

`Database.changeVersioning(String resourceName, VersioningType versioning, int revisionsToRestore)` will rewrite all revisions of the resource so they are stored the way they would have been had the resource always used the given versioning approach and number of revisions to restore. A `revisionsToRestore` less than 1 throws an `IllegalArgumentException`. Calling it while the resource is open in a session throws an `IllegalStateException` and changes nothing.

Every revision should read the same as before, down to its node keys, hashes, commit timestamp, author and message and what its indexes, diffs and histories return. The resource configuration reports the new versioning approach and number of revisions to restore, and every revision committed afterwards uses them.

The rewrite takes up the space the new choice implies: with many revisions stored, a resource changed from Full to Incremental or Sliding-Snapshot Versioning takes up less disk space than it did before, and one changed from Incremental or Sliding-Snapshot to Full Versioning takes up more.

This applies to Json and Xml resources stored with FILE_CHANNEL or MEMORY_MAPPED that use all types of versioning. For a resource with any indexes besides path, CAS and name, the call throws an exception and changes nothing.

---

## 7. egglog-schedule-forks

**Base image:** rust · **Words:** 200

Schedule that will run each branch over the e-graph as of when you forked `(fork (saturate arith) (run expand) :keep-if (done))`. `:keep-if` can be omitted and works like `run` `:until` except at the end of each branch any that don't pass it are ignored.

Branches will be merged in order once they have all completed.

- All new terms rows and eqs will be kept, if more than 1 branch creates the same term or even same `(Vec (Vec i64))` it will just be the same term with the eqs merged.
- If a branch sets/modifies function rows those will be updated as if you used `set` the rest won't be.
- Delete/subsume will be done even if another branch modified it.

Rules that were run on an applied branch will not revisit old rows from before the fork but will see new ones made by the fork. If a branch fails or you get a `:no-merge` when trying to apply it will fail your run and not apply anything.

Should work with all sorts (including containers) and `--term-encoding` and `--proofs`. If you use `--mode desugar` it will output the fork so it can be run again the same way.

---

## 8. fe-range-patterns

**Base image:** rust · **Words:** 245

I would like integer ranges as patterns. `lo..=hi` would match all integers between `lo` and `hi` inclusive; `lo..hi` similar but excluding `hi`; `lo..` and `..=hi` unbounded on one side. The ends of the range would all be integer or byte literals or constants; literals would of course be allowed to start with a minus sign, both as an end of a range and as a pattern on their own. As you would expect, only integers would be matchable with ranges, and it would be invalid either to have an empty range or an end with the wrong type.

A `name @ pattern` would match the same things as `pattern`, binding any matched value to `name`, for example `n @ 1..=9`. There would be no further binding of other names by the pattern. If all sub-patterns bound the same names, I would expect those names to be bound by an or-pattern, for example `(x, 0)|(0,x)`.

These would all be valid in any contextual pattern, with identical behaviour when evaluating constants and on all targets. For purposes of exhaustiveness and unreachable code warnings, all integer types would effectively be enumerations. So all possibilities could be explicitly matched without a `_` fallback; any later arm all of whose cases were covered by previous arms would be warned against; and any required-irrefutable patterns would allow appropriately general ranges. Constants appearing as ends of ranges, and all names so bound, would be suitably supported by the code formatter and IDE.

---

## 9. ferret-Keep only the rows LIMIT can read

**Title:** Keep only the rows LIMIT can read

**Base image:** go · **Words:** 262

For a FOR...SORT...LIMIT at Full, no more than offset+count+1 rows should be retained by the sorter during collection. There may be statements between SORT and LIMIT which should continue to be applied to offset+count+1'th row. Once a FOR...IN loop has iterated all its input rows, no discarded row but the last one read should be referenced.

The sort can be limited if there are no other clauses between SORT and LIMIT, and all arguments to the LIMIT are integer constants, parameters, or variables (LET, function argument, other loop variable...) set outside this loop and not obscured by a VAR declared by the SORT. The presence of any other clause, such as FILTER, COLLECT or another SORT, or an argument which can vary, such as a VAR, member or function call, precludes this. Values of any type may be supplied, as per LIMIT. All types of keys are acceptable, provided no assignment to or deletion of any member is in the query. Under whatever name, the corresponding functions ARRAYS::MUT and OBJECT::MUT will all be considered an assignment.

There would be 1 DSETLIM per such limited sort in the disassembly. No such instruction for None, Basic or with debugging on.

All other behavior should be unchanged from Basic. Once it starts down the ordered list of rows, a failed comparison will cause it to stop. Exactly what is compared, the number of comparisons, hence whether any fail, may be different from Basic.

This would apply to inner loops, after COLLECT, inside functions and sub-queries, and after serializing to, and deserializing from, JSON or msgpack.

---

## 10. geode_move_to_disk_store

**Base image:** jvm · **Words:** 248

Multiple disk stores can be used for Geode. Occasionally we wish to move a persistent region to a different disk store, perhaps so that it can benefit from faster disks. Currently this is achieved by exporting the data, then deleting and re-creating the region. This results in each entry being re-created, and resetting of expiry and entry statistics. OQL indexes are also re-created. Furthermore, the application's Region objects referencing this region are invalidated.

Provide a method, Region.moveToDiskStore(String diskStoreName), which enables movement of an active persistent region between disk stores, without these negative consequences. Apart from the disk store, the application is unaware of the region's movement. Alongside the region, all data it stores on disk (including overflow and Lucene indexes) also moves. Sub-regions and regions co-located with it remain unaffected. No data should be lost during the move, including data written while it runs. If the member crashes in the middle of a move, what is left on disk doesn't matter.

On restart, the region should be able to re-initialise itself solely from the new store, even if the previous store's directories no longer exist. The previous store must not store any data relating to the region. Do not allow movement if there is no target disk store, if data for a region already exists in the target disk store for this path, if the region is not persistent or if the region has configured its own disk directories, and if the region is hosted on another member.

---

## 11. ladybug-single-direction-rels

**Base image:** cpp · **Words:** 283

Any rel table with storage_direction 'fwd' or 'bwd' is expected to act the same as one defined with 'both' (the default), except of course that only columns for the relevant direction will be stored, that is, shown by CALL storage_info. So all of the following statements should be legal on such a rel table and produce identical results, including any error, to those on the corresponding 'both' table.

These include all MATCH and OPTIONAL MATCH, directed either way or with no direction, over only such rel tables and over combinations of different directions, with labels or no label, including within EXISTS() and COUNT(); variable length and shortest paths; CREATE, MERGE, SET, DELETE its rels; COPY from queries to such a table; CREATE REL TABLE ... AS to create such a table; DELETE, DETACH DELETE nodes of connected node tables; CREATE CONSTRAINT ... IS UNIQUE, including the associated writes. 

They should all work within user-defined transactions and persist after closing and reopening the DB. Exporting then IMPORT DATABASE of the DB should result in a table with the original storage direction.

It should be possible to alter the storage_direction of a current rel table to 'fwd', 'bwd', or 'both' (for example ALTER TABLE knows SET (storage_direction='bwd')). After this statement, CALL table_info will show this in its storage_direction column, all of the above statements will continue to work and return identical results, and at the next or subsequent checkpoints CALL storage_info should show only the appropriate columns. Of course, if rolled back, the storage direction reverts. Any other value will result in the same error as for CREATE REL TABLE, while specifying any other option, or applying it to a node table, is an error.

---

## 12. prql__prql__kh722w8mfxn279f2wwpghge2g18hqbqa

**Base image:** rust · **Words:** 225

I'd like to be able to map database errors in the resulting SQL to spans of PRQL. So add `prqlc::compile_with_source_map(prql: &str, options: &Options) -> Result<(String, Vec<(std::ops::Range<usize>, Span)>), ErrorMessages>`, returning exactly the output of `compile` plus all the byte ranges in that SQL corresponding to PRQL spans.

All column references and scalar literals used in the SQL, originating from the PRQL, should each appear here as their own entry with a range covering just that text, mapping to the minimal corresponding expression in the PRQL. This regardless of any duplications, moving, inlining, folding and so on by the compiler; for example, a set operation may appear as joins, and the SQL can refer to a column in more places than the PRQL does, such as selecting it out of a CTE or ordering by it because some target needs that. There will also be some additional values spelled out by the SQL but left implicit in the PRQL, namely what an aggregation evaluates to if there are no matching rows, and null for any case else clause. These need entries too, mapping to whatever minimal expression determines each of them. Conversely, take limits and offsets, however the SQL ends up writing them, and units from date.trunc, if a target writes them as keywords such as DAY in BigQuery, are not required, nor are units from date.diff.

---

## 13. resource_fork

**Base image:** jvm · **Words:** 326

The only ways to experiment with an earlier revision of a resource are to revert (thereby appending another revision) or duplicate the entire database, since there is just a single revision history. It would be useful to be able to create another resource "starting" from any given revision of an existing resource.

Given some resource and revision number, Database.forkResource(String resourceName, int revision, String newResourceName) would return a new resource, newResourceName, in the same DB, comprising the original resource from revision 1 to and including the requested revision. As with the existing resource, all details would be available, for example, contents and node keys, times, commit messages and users, path summary, indexes, history of items and differences between revisions. Obvisouly nothing from subsequent revisions would be kept.

Subsequent changes to either resource would be independent, so commits would only appear against the relevant resource; deleting the "parent" resource would have no effect on this new child resource; and all aspects of the "parent" resource would appear unchanged by creation of the child.

This should be possible irrespective of json or xml, versioning scheme, storage mechanisms, encryption, and presence of temporal aggregates, and also while the original is being written to. If the original is encrypted the fork would keep its settings but get a new key of its own instead of a copy, so neither key would be able to read anything of the other resource. An IllegalArgumentException would be thrown and nothing created for a revision less than 1 or greater than the latest, non-existent resource or existing resource name.

Appropriate queries would also be useful to fork json and xml resources the same way: jn:fork-resource($database, $resource, $revision, $new-resource) and xn:fork-resource with the same parameters. The REST API should be able to fork too with POST /{database}/{resource}/fork?revision=..&name=.. and so should the MCP server when sirix_create_resource is given a fork_from resource and a revision or snapshot (this would also keep the snapshot labels up to that revision).

---

## 14. rhai-artifact-modules

**Title:** Keep embedded modules when writing Grain artifacts

**Base image:** rust · **Words:** 309

A Grain program compiled from an AST made by `Engine::compile_into_self_contained` can refer to imported modules. However, these are all omitted by `Program::write`, so the program read back gives `ErrorModuleNotFound` at its first import. All such modules should be included in the artifact, and on any engine the program read back should give the same results, scope and errors as the self-contained AST under the walker, with the same source reported for each frame, the same errors from `import` statements wherever they are, and call depth running out at the same call, callbacks from native functions such as `map` included.

All modules transitively imported by the script are subject to this, regardless of where they come from, including modules constructed from a Grain program, even one read from an artifact, whose top-level code has already run and should not be written. Of course, the artifact should hold only one copy of any module reachable via different sequences of imports, even if each of those imports was handed a separate copy of it. A module function that came without an environment of its own, as those of `AST::shared_lib` do, should look up names and answer `is_def_fn` in the calling script's library, as the walker does, even about itself.

Written with `write_stripped` and given its `Sidecar` back, the program should report every position the walker does, inside module functions too.

Any native function, host-type data, value shared with a closure, function which cannot be compiled to Grain, or modules or values nested more than 256 deep, whether in the module itself or in any module it imports, should result in a `WriteError` naming the import path, for both `write` and `write_stripped`, while closures and curried function pointers that share no value are written like any other value, even several in one module. All of the above also holds under `no_function` and `no_object`.

---

## 15. sirixdb__sirix__kh7f0ctr4gz27tf40733tsqze58jr3j9

**Base image:** jvm · **Words:** 210

As per the specification, there should be some precondition checking possible when doing a write, and it explicitly states that currently none exists. All of this should be available from the Java APIs (JSON and XML) and from REST with its failure responses, according to the specification, including anything the specification says it depends on.

There is some freedom of choice of names in the Java API according to JAPI-111. I would like these: both read and write transactions would have a method `getWriteToken()`, returning a `WriteToken`, from which `incarnationId()` and `revision()` can be determined. Write transactions would additionally have `checkPrecondition(WritePrecondition)`. Appropriate `WritePrecondition`s would be generated by `WritePrecondition.node(WriteToken, long nodeKey)`, `.insertionPoint(WriteToken, long parentKey, long anchorKey, InsertPosition)` and `.resource(WriteToken)`. If the precondition does not match, a `SirixPreconditionFailedException` would be thrown, allowing access to the checked token via `token()` and to the current token of the resource via `currentToken()`.

REST would move to these write tokens at the same time, so its existing precondition based on a node hash goes. A refused query changes no resource, apart from anything the query had itself already committed before it was refused. A write with no precondition would continue to be accepted, and so would a REST request without one unless the resource requires them.

---

## 16. teavm

**Base image:** jvm · **Words:** 334

The bodies of all methods are regenerated each time, if applicable, on subsequent builds.

All the following classes are in a new package, `org.teavm.backend.wasm.cache`. `WasmGCTarget.setFunctionCache` accepts an implementation of `WasmGCFunctionCache`, whose API consists of just `get` (given a `MethodReference` and `CacheStatus`) and `store` (given a `MethodReference`, a `WasmGCCachedFunction` and a `Supplier` of `String[]`). As suggested by the name, `WasmGCCachedFunction` contains the function body in encoded form, that is, it can be constructed given the corresponding `byte[]` and return these bytes via `getData()`. The `Supplier` supplies the names of all classes whose state affects the body. Provided none of these needs to be regenerated, the corresponding function may be returned from the cache.

If the body generated for a method would be identical to one previously generated, the latter will be used, and the resulting Wasm module will behave the same as one generated from scratch, apart from retained source positions of the old body for debugging. Such a function body would not then be passed to `store`. On the other hand, any method body generated, if eligible, is passed to `store`. Any ordinary method body is eligible, including library calls, casts, arrays, strings and exception handling. Any suspending, intrinsic or native method, or one that calls JavaScript through JSO or reads metadata resources from `org.teavm.platform.metadata`, however, may be regenerated. If a method is regenerated, any old cached copy will not subsequently be used, regardless of whether this new body was suitable to store.

`DiskWasmGCFunctionCache` stores the bodies under a given directory. Further instances created given the same directory can read what it has written following `flush()`.

This describes behaviour with optimization levels `SIMPLE` and `ADVANCED`, including builds that also reuse optimized programs through a `ProgramCache`; in every such build the module behaves the same as one generated from scratch. When other classes change, a body is regenerated only if it uses one of them, directly or as an ancestor of a class it uses, or if the change alters the code generated for it.
