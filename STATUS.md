# Status

- **Current milestone:** M2 (Styles, skeletons, and numbering systems) — starting.
- **Last done:** M1 complete and the locale-data groundwork landed (`516d7d6`): locale date/week data wired from the generated CLDR tables, swift-tz real zone offsets, weekday `E`/`c` widths corrected to LDML, and the week-of-year algorithm rewritten to ICU's rule. Conformance: 172747/533988 cases pass, expected-failures.txt pruned to 361241. check.sh green; CI run 53068242248 in progress on `516d7d6`.
- **Next step:** M2 — the full/long/medium/short date and time styles with their combining patterns (`atTime` included), skeleton matching with field-width adjustment and `appendItems`, the `hc` extension and `j`, `J`, and `C`, and digits in every numbering system the locale's data names. Done when every style and skeleton fixture passes for every locale.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.