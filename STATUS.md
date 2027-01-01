# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 21: the midnight-wrapping day-period range. A `_from`/`_before` range whose start is after its end (e.g. Hebrew night1 22:00–03:00) now matches `hour >= from OR hour < before` instead of never matching, so the Hebrew `Bh(0)` gives "12 לילה" (night) instead of "12 חצות" (midnight). Conformance: 494399/533988 cases pass (up from 490973), expected-failures.txt 39589. check.sh green.
- **Next step:** M3 — the residual failures: the remaining synthesized skeletons (Um/Us/QH/QHm/yQGy year/quarter combinations), and the fa/th Persian/Buddhist calendars. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.