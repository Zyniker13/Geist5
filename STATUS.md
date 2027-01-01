# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 9: the GMT offset hour/minute separator is now locale-specific. `formatGMTOffset` reads the separator between the hour and minute placeholders from the locale's `hourFormat` positive half, so Danish/Finnish/Indonesian "GMT+5.30"/"UTC+5.30" (dot) match ICU instead of "GMT+5:30". Conformance: 398563/533988 cases pass (up from 398527), expected-failures.txt 135425. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, the `z` field's historical metazone coverage edge cases (out-of-range instants fall back to GMT in ICU), and the Asia/Kolkata → Asia/Calcutta metazone alias. Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.