# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 24: the `E`/`EE` skeleton's exact-match width bump. ICU's `adjustFieldTypes` bumps the format day-of-week (`E`) field's width to at least 3 even on an exact availableFormat match ("E" widths 1–3 are equivalent), so the Norwegian "E" skeleton that matches the "cccccc" availableFormat now formats at width 3 (the abbreviated "tor.") instead of width 6 (the narrow "T"). The stand-alone `c` field keeps its numeric widths 1–2. Conformance: 501510/533988 cases pass (up from 501426), expected-failures.txt 32478. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons for non-en locales (the comma separator and time-part widths vary), the ja/zh month-name doubling (MMMdd/LLL/LLLL), and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.