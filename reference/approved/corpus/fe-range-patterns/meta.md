---
Title: range-patterns
Repository: https://github.com/argotorg/fe
Commit: 61fc4eeec37019d77047cdc8df5d6b5cf5c5f844
Language: rust
Category: feature_request
Submission: https://shipd.ai/quests/olympus/challenges/kh79676spdk9xcc5ztk662rnbd8jtqtf
Version: v1
Accepted: 2026-11-26 00:11 UTC
---

# Problem Description

I would like integer ranges as patterns. `lo..=hi` would match all integers between `lo` and `hi` inclusive; `lo..hi` similar but excluding `hi`; `lo..` and `..=hi` unbounded on one side. The ends of the range would all be integer or byte literals or constants; literals would of course be allowed to start with a minus sign, both as an end of a range and as a pattern on their own. As you would expect, only integers would be matchable with ranges, and it would be invalid either to have an empty range or an end with the wrong type.

A `name @ pattern` would match the same things as `pattern`, binding any matched value to `name`, for example `n @ 1..=9`. There would be no further binding of other names by the pattern. If all sub-patterns bound the same names, I would expect those names to be bound by an or-pattern, for example `(x, 0)|(0,x)`.

These would all be valid in any contextual pattern, with identical behaviour when evaluating constants and on all targets. For purposes of exhaustiveness and unreachable code warnings, all integer types would effectively be enumerations. So all possibilities could be explicitly matched without a `_` fallback; any later arm all of whose cases were covered by previous arms would be warned against; and any required-irrefutable patterns would allow appropriately general ranges. Constants appearing as ends of ranges, and all names so bound, would be suitably supported by the code formatter and IDE.
