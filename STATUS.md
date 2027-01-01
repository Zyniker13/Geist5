# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 8: the week-of-month (`W`) field rewritten to ICU's `Calendar::weekNumber` rule — the week number is `(day + periodStartDayOfWeek - 1) / 7`, incremented when the first week is at least `minimalDays` days, so a day in a partial week that belongs to the previous month gets week 0 (e.g. German 1950-01-01 → 0). Conformance: 398527/533988 cases pass (up from 397711), expected-failures.txt 135461. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, and the `z` field's historical metazone coverage edge cases (America/New_York 1945/1950/1969/9999 fall back to GMT in ICU). Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.