# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 26: the skeleton matcher's numeric/non-numeric mismatch rule. ICU's `adjustFieldTypes` keeps the found pattern's field length when the pattern field and the skeleton field disagree on whether they are numeric (a numeric pattern field matched by a non-numeric skeleton field, or vice versa); the standalone day of week (`c`/`e`) is exempt. This stops the Japanese "M月" pattern (numeric M at width 1) from being widened to the `LLLL` skeleton's width 4 and doubling the 月 — ja/zh `LLLL` now match. Conformance: 502641/533988 cases pass (up from 502557), expected-failures.txt 31347. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons for non-en locales (the comma separator and time-part widths vary), and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.