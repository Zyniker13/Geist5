# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 29: the `v` field's generic-name resolution confirmed. ICU's `v` field is the generic non-location format (the en `America_Eastern` metazone gives "ET", its generic short, not "EST" its standard); the `formatSpecificZone` keeps the generic-name logic. An attempt to resolve the metazone standard/daylight name by DST type (for the hi `India` metazone's "IST") regressed the en/ar `v` cases and was reverted. Conformance: 504697/533988 cases pass (up from 504685, +12 el Etc/UTC Hmv), expected-failures.txt 29291. check.sh green.
- **Attempted and reverted:** the Um/Us/QH/QHm synthesized skeletons via the locale's `dateTimeFormats` join (regresses sw/pt/id/da, `docs/decisions/0003`); the `v` field's metazone standard/daylight resolution (regresses en/ar `v`, the `v` field is the generic name); the zone skeletons' `appendItems` "Timezone" position (fixes zh/my zone-before but double-counts the bg "ч." marker and breaks hr's parenthesized form — the bg/hr `availableFormats` already carry the zone marker in the time pattern); the `z`/`v` field-class unification (ICU has a single ZONE type, but unifying them regressed 10573 cases — the zone-bearing availableFormats `Hmv`/`hmv`/`Hmsv`/`hmsv` match the wrong patterns once `z` and `v` share a class).
- **Investigated, not fixed:** the `MMd` skeleton's width adjustment (480 cases across ar/hi/zh/ru/en-GB/en-IN and others). ICU gives locale-specific month/day widths (ar "1‏/01" month 1 day 2, zh "01/1" month 2 day 1) that ICU's `adjustFieldTypes` rules 2a/2b do not explain; the library's `max(skeletonWidth, patternWidth)` matches the en/de/fr/it/ja locales but not ar/hi/zh/ru/en-GB/en-IN. A speculative fix risks a large regression (the exact-match width adjustment regressed 8738 cases), so it stays an expected failure pending an ICU-source-verified rule.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons (blocked on the `dateTimeFormats` divergence), the `MMd` skeleton width adjustment (480 cases, ICU rule unverified), the `Hmz`/`jmz` 24-hour zone skeletons (hour width 2; the `z`/`v` unification that would fix them regressed 10573 cases), the zh/my zone-before skeletons, and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.