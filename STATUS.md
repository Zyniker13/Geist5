# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 5: the interval and relative-time fixtures and the harness wiring. `scripts/make-m4-fixtures.py` generates 24024 interval cases (the greatest-difference skeletons at interval pairs exercising the same-day/same-month/same-year/multi-year/DST-spring-forward greatest differences) and 16848 relative cases (the numeric and words forms across the long/short/narrow styles and the year/quarter/month/week/day/hour/minute/second units) via the ICU4C C generators (`scripts/gen-interval-fixtures.c`, `gen-relative-fixtures.c`, converted to batch mode). The harness (`ConformanceHarness.swift`) runs the `interval` and `relative` kinds. Conformance: **574860 cases** (533988 + 40872 M4), **563197 pass**, **11663 M4 failures listed** in expected-failures.txt (11611 interval, 52 relative), 0 harness errors. The relative formatter is nearly complete (52 failures, all en-GB/en-IN numeric off=±1). The interval formatter has 11611 failures, clustered by skeleton: yMdhm 2184, Hm 2011, hms 1666, Hms 1666, hm 1652, yMMMMd 1127, Md 727, yMMMd/yMd 154 each, GyMMM/yQQQ 135 each.
- **Failure analysis (interval):** the big clusters are (a) the time-only skeletons (hm/Hm/hms/Hms, 6995) with a DATE greatest-difference — ICU prepends the full date to the time range ("1/1/1970, 12:00 AM – 1/2/1970, 12:00 AM") via ICU's algorithm-generated date+time interval patterns (`genSeparateDateTimePtn`/`genIntervalPattern`: when year/month/day differs, concatenate the two full date+time expressions); (b) the yMdhm composite skeleton (2184), same date+time mechanism; (c) locale-specific interval patterns (yMMMMd, Md, yMMMd, yMd, GyMMM, yQQQ). The fix is to implement ICU's date+time interval fallback: when the greatest-difference field is a date field, format each end with the full date+time (the locale's dateTimeFormats combining pattern with the skeleton's date and time parts).
- **Next step:** M4 — implement the date+time interval fallback (ICU's `genSeparateDateTimePtn`/`genIntervalPattern` date+time concatenation) to reduce the 11611 interval failures, then the en-GB/en-IN relative numeric off=±1 cases. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.