# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 7: the locale-specific GMT offset sign. `formatGMTOffset` now takes the negative sign (and any separator before it) from the locale's `hourFormat` negative half, so locales using the Unicode minus (U+2212, e.g. Swedish "GMT−5", French "UTC−5") or a space before the sign (Croatian "GMT -5") match ICU. Conformance: 397711/533988 cases pass (up from 397663), expected-failures.txt 136277. check.sh green.
- **Next step:** M3 — the remaining time zone forms: the `O`/`Z`/`V`/ISO 8601 zone fields, and the `z` field's historical metazone coverage edge cases (America/New_York 1945/1950/1969/9999 fall back to GMT in ICU). Done when every time zone fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.