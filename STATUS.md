# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 13: the `z` field's generic long form. `formatGenericZone(width:)` now takes the width: width 1–3 is the generic short (the metazone/zone short name for the instant's DST type), width 4+ (`zzzz`) is the generic long (the metazone/zone long standard/daylight name, e.g. Arabic "التوقيت العالمي المنسق", German "Koordinierte Weltzeit" for Etc/UTC). Conformance: 447041/533988 cases pass (up from 439553), expected-failures.txt 86947. check.sh green.
- **Next step:** M3 — the residual failures: the synthesized skeletons ICU's DateTimePatternGenerator produces with no availableFormats match (Um/Us/QH/QHm/yQGy/hmz/Hmz/jmz, the `B` flexible day period, the `EE` skeleton's format-vs-standalone weekday, and the `MMd`/`jm` separators). Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.