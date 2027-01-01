# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 2: digit localization for the locale's numbering system. The locale's `defaultNumberingSystem` is vendored (numbers.json for every fixture locale) and carried in `LocaleDateData`; `PatternFormatter.localizeDigits` converts the computed numeric field values (year, month/day/hour/minute/second numbers, week, day-of-year, fractional seconds, and the GMT offset) to the locale's digits, while literal names (era, month/weekday/quarter/day-period names, which may carry ASCII digits like "Q1") are kept verbatim. The conversion is width-aware (Q/M width 1–2 are numbers, 3–5 are names). Conformance: 380810/533988 cases pass (up from 371254), expected-failures.txt 153178. check.sh green.
- **Next step:** M3 — the full time zone fallback chain: the exemplar city/country with the region format for `v` (Europe/Berlin → "Germany Time"), the metazone by date with historical bounds, and the remaining `O`/`Z`/`V`/ISO 8601 forms. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.