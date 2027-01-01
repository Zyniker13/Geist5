# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 23: the yQGy skeleton's localized quarter word. The synthesized year/quarter skeleton's literal is now the locale's quarter display name from `dateFields.json` ("quarter" en, "Quartal" de, "trimestre" fr, "四半期" ja), so German "1970 n. Chr. (Quartal: 1)" and French "1970 ap. J.-C. (trimestre: 1)" match. `LocaleDateData` now carries the `dateFields` table. Conformance: 501426/533988 cases pass (up from 499242), expected-failures.txt 32562. check.sh green.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons for non-en locales (the comma separator and time-part widths vary), and the remaining scattered skeleton/dateTimeStyle cases. The Europe/London and Europe/Dublin metazone-standard cases (~1242) are a known data divergence between the vendored `cldr-dates-full` package and ICU's build, recorded in `docs/decisions/0002-british-irish-metazone-standard.md`. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.