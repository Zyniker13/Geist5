# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 18: the `EE` skeleton's format-vs-standalone weekday. The skeleton matcher now records whether the skeleton's day-of-week field is the FORMAT form (`E`, no numeric form) or the stand-alone form (`c`, numeric at widths 1–2); for an `E` skeleton it keeps a matched `ccc` pattern at width ≥ 3 so it stays a name ("Thu") instead of collapsing to the `c` numeric form ("5"). Conformance: 476111/533988 cases pass (up from 473003), expected-failures.txt 57877. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz), and the fa/th Persian/Buddhist calendars. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.