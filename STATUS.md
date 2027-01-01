# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 1: date/time styles and skeletons wired. `LocaleDateData` now carries the locale's dateFormats, timeFormats, dateTimeFormats, and atTime patterns from the generated CLDR tables; `PatternFormatter.formatStyle` combines the date and time patterns with the locale's date-time combining pattern; `PatternFormatter.formatSkeleton` matches the skeleton against the locale's availableFormats; the harness calls the new `DateFormat.format(instant:dateStyle:timeStyle:)` and `format(instant:skeleton:)` methods. Conformance: 246677/533988 cases pass (up from 172747), expected-failures.txt pruned to 287311. check.sh green.
- **Next step:** M2 — skeleton matching with field-width adjustment and appendItems (the current skeleton match is exact-only), the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.