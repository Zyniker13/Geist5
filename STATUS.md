# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 19: the localized GMT short vs long form. The `z` field's localized-GMT fallback now depends on the width: width 1–3 is the short form ("GMT-5", hours unpadded, zero minutes omitted), width 4+ (`zzzz`) is the long form ("GMT-05:00", hours zero-padded, minutes always shown). Arabic "غرينتش-05:00" (long) and "غرينتش-5" (short) now match ICU. Conformance: 479891/533988 cases pass (up from 476111), expected-failures.txt 54097. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz/hmsz), and the fa/th Persian/Buddhist calendars. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.