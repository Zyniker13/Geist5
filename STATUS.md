# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 4: the root locale's date data. Vendored the root's `ca-gregorian.json` (extracted from CLDR `root.xml`: placeholder month names M01–M12, weekday names, BCE/CE eras, date/time formats, 55 availableFormats) and the root fallback now uses CE/BCE eras. `eraNames(from:)` falls back to `eraAbbr` when `eraNames`/`eraNarrow` are absent (the root aliases them). Conformance: 385530/533988 cases pass (up from 385110), expected-failures.txt 148458. check.sh green.
- **Next step:** M3 — the full time zone fallback chain: the exemplar city/country with the region format for `v` (Europe/Berlin → "Germany Time"), the metazone by date with historical bounds, and the remaining `O`/`Z`/`V`/ISO 8601 forms. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.