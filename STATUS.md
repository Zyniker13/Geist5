# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 4: day-period names and the missing fixture locales wired. `LocaleDateData` now carries the locale's day-period names (am/pm, wide/abbreviated/narrow) from the generated CLDR tables; `PatternFormatter.formatDayPeriod` gives the abbreviated form at widths 1–3, the wide at 4, and the narrow at 5. The `fa`, `he`, and `sw` locales were missing from the generated date-data tables (and `zh`/`vi` were in a seventh batch table the resolver did not read); both fixed, so every fixture locale now has its CLDR data. Conformance: 331247/533988 cases pass (up from 299656), expected-failures.txt pruned to 202741. check.sh green.
- **Next step:** M2 — the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.