# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 1: the `z` (generic) and `v` (specific/exemplar) time zone fields wired. `PatternFormatter` now carries the time zone name and instant; `formatGenericZone` gives the metazone short name for the instant's DST type (EST/EDT), the zone's own short name (UTC), or the localized GMT (GMT-5, GMT+5:30); `formatSpecificZone` gives the metazone generic short (ET), the zone's long generic, or the localized GMT. `TimeZones` resolves the zone's metazone from the CLDR metaZones data and the offset/DST from swift-tz. The dateTimeStyle fixtures still fail because their time patterns need the full zone fallback chain. Conformance: 371254/533988 cases pass (up from 365187), expected-failures.txt pruned to 162734. check.sh green.
- **Next step:** M3 — the full time zone fallback chain: the exemplar city/country with the region format for `v` (Europe/Berlin → "Germany Time"), the metazone by date with historical bounds, and the remaining `O`/`Z`/`V`/ISO 8601 forms. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.