# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 16: the skeleton matcher's distance now mirrors ICU's DateTimePatternGenerator width weights. A numeric-width field (month/day/year/quarter/hour/minute/second/week, width 1–2) encodes as `NUMERIC + width`, so two numeric widths are close; a name width (abbreviated/wide/narrow, or the day-of-week/era/day-period names) encodes as a large negative weight, far from the numeric range. This is why "MMd" (numeric month) now matches the availableFormat "Md" ("M/d", slash) instead of "MMMd" ("MMM d", space). Conformance: 465379/533988 cases pass (up from 463225), expected-failures.txt 68609. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz), the `EE` skeleton's format-vs-standalone weekday, and the `jm` narrow no-break space. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.