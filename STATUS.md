# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — in progress.
- **Last done:** M2 step 3: skeleton field-class matching with width adjustment. `PatternFormatter.formatSkeleton` now matches a skeleton against the locale's availableFormats by field CLASS (ICU treats E/c day-of-week and M/L month as equivalent), prefers the closest-width match, and breaks ties deterministically by the smallest availableFormat key (the dictionary order is not, which caused non-deterministic counts across runs). The matched pattern's field widths are adjusted to the skeleton's. Conformance: 299656/533988 cases pass (up from 267089), expected-failures.txt pruned to 234332. check.sh green.
- **Next step:** M2 — the `hc` extension and `j`, `J`, and `C` fields, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.