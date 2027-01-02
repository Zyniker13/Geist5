# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 11: the same-day TIME range case for date+time composite skeletons. (Step 6, `861d5ff`) the date+time interval fallback, +5040. (Step 7, `8f58822`) fa/th ca=gregory, +784. (Step 8, `8bbad3f`) the best-match-skeleton interval pattern lookup, +781. (Step 9, `5631f80`) the date+time composite skeleton synthesis, +1302. (Step 10, `3b4c857`) the hour interval-pattern letter, +345. (Step 11, `0aa81f8`) the same-day TIME range case (date+time composite + TIME greatest-difference → date once + time range via the time fields' interval pattern + the dateTimeFormats SHORT combining), +504. Conformance: **571953/574860 cases pass**, **2907 M4 failures listed** (2855 interval, 52 relative), 0 harness errors, CI green.
- **Failure analysis (interval, 2855):** the clusters are (a) Md 688 — mostly root (no intervalFormatFallback in the vendored data; ICU uses a built-in thin-space "{0}\u2009–\u2009{1}"). (b) yMdhm 378 — the root residual (root has no intervalFormats, ICU built-in defaults) plus a few locales. (c) time-only hm/Hm/hms/Hms 1400 — the sw/pt/da date+time comma: ICU uses a COMMA between the date and time in the date+time interval ("1/1/1970, 12:00 AM") even though the sw/pt/da dateTimeFormats is "{1} {0}" (space), while ja (also "{1} {0}") uses a space — ICU does NOT use the locale's dateTimeFormats combining for the date+time interval; the separator source is unresolved (the ICU build's behavior, like the en-GB v-field anomaly). (d) yMMMMd 259 — the ja/ko month-width residual.
- **Next step:** M4 — resolve the date+time interval separator source (why sw/pt/da use a comma but ja a space, despite the same "{1} {0}" dateTimeFormats), then the root thin-space interval fallback, then the ja/ko month-width. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.