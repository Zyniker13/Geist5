# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 22: the year/quarter skeleton synthesis. When a skeleton is a year/quarter combination (`Um`, `Ums`, `Us`, `QH`, `QHm`, `yQGy`) and no availableFormats match, the matcher synthesizes a pattern: a date part (year or quarter) and a time part (hour/minute/second) combined with a comma, or the era-quarter form "y G (quarter: Q)". English "1970, 0" (`Um`), "1, 00" (`QH`), "1970 AD (quarter: 1)" (`yQGy`) now match. Conformance: 499242/533988 cases pass (up from 494399), expected-failures.txt 34746. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14790 cases) and the remaining scattered skeleton/dateTimeStyle cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.