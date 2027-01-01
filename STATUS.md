# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 12: the dateTimeFormats/atTime `{0}`/`{1}` convention corrected. The CLDR convention is `{0}` = the TIME and `{1}` = the DATE (e.g. en `"{1} at {0}"` → "date at time"); `applyCombining` had them swapped, so every combined date-time style came out time-first. Fixing the swap lifted conformance by 36048 cases. Conformance: 439553/533988 cases pass (up from 403505), expected-failures.txt 94435. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, and the residual dateTimeStyle/skeleton failures (the zone long generic in the time patterns, e.g. German "Koordinierte Weltzeit" for Etc/UTC). Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.