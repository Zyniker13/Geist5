# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 11: the metazone coverage and the Asia/Kolkata alias. `TimeZones.metazone(for:at:)` now matches ICU: the `_from`/`_to` bounds are parsed as UTC and compared against the UTC instant, with the default coverage [1970-01-01 00:00, 9999-12-31 23:59] UTC, so instants before the epoch or after 9999 fall back to the localized GMT. `utcString` uses floor division so pre-epoch instants format correctly. A small zone-alias map resolves Asia/Kolkata → Asia/Calcutta (the CLDR metaZones key). Conformance: 403505/533988 cases pass (up from 403123), expected-failures.txt 130483. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.