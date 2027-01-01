# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 25: the skeleton matcher keeps the matched availableFormat's field width when the skeleton's field width equals the matched key's field width. This stops a pattern like the Japanese "M月" (month + the literal 月, whose month name already ends in 月) from being widened to "MMM月" and doubling the 月 — the ja/zh `LLL`/`MMMdd` skeletons now match. Conformance: 502557/533988 cases pass (up from 501510), expected-failures.txt 31431. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons for non-en locales (the comma separator and time-part widths vary), the ja `LLLL` month doubling, and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.