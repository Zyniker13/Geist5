# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 5: numeric field widths corrected. The hour (`h`/`H`/`K`/`k`), minute (`m`), and second (`s`) fields now give the unpadded number at width 1 and the 2-digit padded number at width 2+, per LDML (previously `H`/`m`/`s` padded to 2 even at width 1). PatternTests updated to the corrected widths. Conformance: 338307/533988 cases pass (up from 331247), expected-failures.txt pruned to 195681. check.sh green.
- **Next step:** M2 — the era (`G`) names from the locale's CLDR data (currently hard-coded "AD"/"BC"), the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.