# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 2: the library's interval formatting (`Sources/DateFormat/IntervalFormatter.swift`), following ICU's `DateIntervalFormat` (icu4j `DateIntervalFormat.java` / `SimpleDateFormat.isFieldUnitIgnored`). `greatestDifference` picks the largest differing calendar field (era/year/month/day/am-pm/hour/minute/second); the locale's `intervalFormats[<skeleton>][<letter>]` pattern is split at the first repeated pattern letter (ICU's `splitPatternInto2Part`) and each part formatted with the corresponding date; when the locale has no pattern for that field, ICU's `isFieldUnitIgnored` decides (field finer than every field in the skeleton's best pattern → single date, else the locale's `intervalFormatFallback` "{0} – {1}" with both dates). Added `PatternFormatter.bestPatternForSkeleton` and the public `DateFormat.format(fromInstant:toInstant:skeleton:)`. Verified against the ICU4C C generator (`scripts/gen-interval-fixtures.c`): en yMMMd same-day/single-date, same-month/year, multi-year; en hm/Hm/hms time ranges; ja yMMMd — 7/8 probe cases match ICU exactly (the date+time same-day `yMdhm` case still differs, left for a later step). Also vendored the CLDR 49.1 plural rules (`data/cldr/plurals.json`) and added `scripts/gen-interval-fixtures.c` (M4 step 1). Full suite green (533988/533988), expected-failures.txt EMPTY.
- **Next step:** M4 — generate the interval and relative-time fixtures, wire the harness, and build the relative-time formatting (numeric + the yesterday/tomorrow words from `dateFields.json` with the plural rules). Done when every interval and relative-time fixture passes and expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.