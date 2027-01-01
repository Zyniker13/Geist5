# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 7: the date-time combining pattern now uses the locale's atTime format ("{1} 'at' {0}" for the full/long date styles, "{1}, {0}" for medium/short) and unquotes the quoted literals in it. The dateTimeStyle fixtures still fail because their time patterns carry the `z` time-zone field, which lands in M3. Conformance: 365187/533988 cases pass, expected-failures.txt 168801. check.sh green.
- **Next step:** M2 — the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names; then M3 (time zone names) to unblock the dateTimeStyle and time-zone skeletons. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.