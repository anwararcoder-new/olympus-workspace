For a FOR...SORT...LIMIT at Full, no more than offset+count+1 rows should be retained by the sorter during collection. There may be statements between SORT and LIMIT which should continue to be applied to offset+count+1'th row. Once a FOR...IN loop has iterated all its input rows, no discarded row but the last one read should be referenced.

The sort can be limited if there are no other clauses between SORT and LIMIT, and all arguments to the LIMIT are integer constants, parameters, or variables (LET, function argument, other loop variable...) set outside this loop and not obscured by a VAR declared by the SORT. The presence of any other clause, such as FILTER, COLLECT or another SORT, or an argument which can vary, such as a VAR, member or function call, precludes this. Values of any type may be supplied, as per LIMIT. All types of keys are acceptable, provided no assignment to or deletion of any member is in the query. Under whatever name, the corresponding functions ARRAYS::MUT and OBJECT::MUT will all be considered an assignment.

There would be 1 DSETLIM per such limited sort in the disassembly. No such instruction for None, Basic or with debugging on.

All other behavior should be unchanged from Basic. Once it starts down the ordered list of rows, a failed comparison will cause it to stop. Exactly what is compared, the number of comparisons, hence whether any fail, may be different from Basic.

This would apply to inner loops, after COLLECT, inside functions and sub-queries, and after serializing to, and deserializing from, JSON or msgpack.
