# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 6: the `v` field's country/exemplar fallback and instant-aware metazone bounds. The `v` field (generic short/long non-location) now follows ICU: the metazone short (width 1) / long (width 4) generic, else the country name with the region format when the zone is its country's primary zone, else the exemplar city with the region format, else the localized GMT. Vendored the territory display names (territories.json) and a zone→country/primaryZones table (from zone1970.tab + CLDR primaryZones). `TimeZones.metazone(for:at:)` resolves the metazone against the `_from`/`_to` wall-clock bounds at an instant. Conformance: 397663/533988 cases pass (up from 388554), expected-failures.txt 136325. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, and the `z` field's historical metazone coverage edge cases (America/New_York 1945/1950/1969/9999 fall back to GMT in ICU). Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.