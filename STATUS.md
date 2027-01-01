# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 17: the `j` skeleton hour cycle is locale-aware. The `j` field (and the `jm`/`jms`/`jmv`/`jmz` skeletons) is the hour in the locale's preferred cycle: a 24-hour-preference locale (its time format uses "H") matches the `H` (hour24) availableFormats and formats "00:00"; a 12-hour locale matches the `h` (hour12) ones and formats "12:00 AM". The root locale synthesizes its cycle from English (12-hour). Conformance: 473003/533988 cases pass (up from 465379), expected-failures.txt 60985. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz), the `EE` skeleton's format-vs-standalone weekday, and the fa/th Persian/Buddhist calendars. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.