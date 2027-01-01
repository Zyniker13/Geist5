# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 10: the root locale's full date data. Vendored the root's `timeZoneNames.json` (hourFormat, gmtFormat, regionFormat, the Etc/UTC "UTC" short name, and the zone exemplar cities) and rewrote the root's `ca-gregorian.json` with the CLDR-resolved month/day/quarter/day-period names (placeholder M01–M12 months, Sun–Sat days, Q1–Q4 quarters, AM/PM day periods at every width, BCE/CE eras). The root now reads from the generated tables like any locale (the dedicated `LocaleDateData.root` fallback is gone). Conformance: 403123/533988 cases pass (up from 398563), expected-failures.txt 130865. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, the `z` field's historical metazone coverage edge cases (out-of-range instants fall back to GMT in ICU), and the Asia/Kolkata → Asia/Calcutta metazone alias. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.