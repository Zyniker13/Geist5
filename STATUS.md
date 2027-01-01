# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 27: the localized GMT offset's direction marks. `formatGMTOffset` now parses the locale's `hourFormat` half like ICU's `parseOffsetPattern`: the sign, ":", and the direction marks (U+200E/U+200F) that the Hebrew and Arabic hourFormats carry are literal text kept in the output. The short form (width 1–3) shows the minutes only when non-zero and drops the trailing direction mark; the long form (width 4+) keeps it. Hebrew "GMT-05:00‎‎" (long) and "GMT-5‎" (short) now match. Conformance: 503341/533988 cases pass (up from 502641), expected-failures.txt 30647. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons for non-en locales (the comma separator and time-part widths vary), and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.