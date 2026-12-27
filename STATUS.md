# Status

- **Current milestone:** M1 (Calendar fields and patterns) — in progress.
- **Last done:** M1 step 2 (`f3fcce1`): pattern parser (LDML Part 4 field letters with widths, quoted literals), pattern formatter (every field letter's widths), the public `DateFormat` API, explicit-pattern fixtures (533988 cases total), and the harness formats the explicit-pattern cases through the library — 88166 pass, removed from expected-failures.txt. 14 PatternTests + 9 CalendarFieldsTests. check.sh green.
- **Next step:** M1 done-when — section-named tests cover each letter (done) and every fixture made from an explicit pattern passes (done for the implemented patterns; the remaining pattern cases need the locale month/weekday names wired, M2). Then M2.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.