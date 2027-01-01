# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 2: quarter names wired. `LocaleDateData` now carries the locale's quarter names (format and stand-alone) from the generated CLDR tables; `PatternFormatter.formatQuarter` gives the number at widths 1–2, the abbreviated name at 3, the wide name at 4, and the narrow name at 5. The `root` locale (a test-fixture artifact ICU synthesizes with placeholder month names "M01"–"M12" and abbreviated forms at wide widths) now has a dedicated `LocaleDateData.root` fallback matching that behavior. Conformance: 267089/533988 cases pass (up from 246677), expected-failures.txt pruned to 266899. check.sh green.
- **Next step:** M2 — skeleton matching with field-width adjustment and appendItems (the current skeleton match is exact-only), the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.