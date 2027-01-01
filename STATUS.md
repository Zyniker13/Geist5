# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 14: the `B` flexible day period. Vendored the CLDR `dayPeriods` supplemental (the per-locale `dayPeriodRuleSet` hour ranges) and implemented `formatFlexibleDayPeriod`: the hour selects the period whose `_from`/`_before` range contains it (the `_at` midnight/noon instants are fallbacks), and the period's name comes from the locale's day-period names. English "in the morning"/"at night"/"in the afternoon"/"in the evening" now match. Conformance: 459727/533988 cases pass (up from 447041), expected-failures.txt 74261. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz), the `EE` skeleton's format-vs-standalone weekday, and the `MMd`/`jm` separators. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.