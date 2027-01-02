# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 10: the hour interval-pattern letter follows the skeleton's hour field. (Step 6, `861d5ff`) the date+time interval fallback, +5040. (Step 7, `8f58822`) fa/th ca=gregory, +784. (Step 8, `8bbad3f`) the best-match-skeleton interval pattern lookup, +781. (Step 9, `5631f80`) the date+time composite skeleton synthesis (yMdhm and friends) + the synthesizeYearQuarter hasOtherDateField guard, +1302. (Step 10, `3b4c857`) the hour interval-pattern letter follows the skeleton's hour field (24-hour skeletons use "H", 12-hour use "h"), +345. Conformance: **571449/574860 cases pass**, **3411 M4 failures listed** (3359 interval, 52 relative), 0 harness errors, CI green.
- **Failure analysis (interval, 3359):** the clusters are (a) yMdhm 882 — the same-day TIME range case: ICU shows the date once + the time range ("1969-12-31 7:00–8:00 PM"), the library shows the full date+time both ends (the date+time fallback only fires for a DATE greatest-difference, not a same-day TIME range; needs ICU's fallbackFormat formatDatePlusTimeRange). (b) time-only hm/Hm/hms/Hms 1400 — locale-specific: the root hm interval pattern separator (root "h:mm–h:mm a" no spaces vs the library's spaces) and the sw date+time combining (ICU uses a comma "1/1/1970, 12:00 AM" but the sw dateTimeFormats is "{1} {0}" space — ICU does not use the sw dateTimeFormats for the date+time interval, unresolved). (c) Md 688 — mostly root (no intervalFormatFallback in the vendored data; ICU uses a built-in thin-space "{0}\u2009–\u2009{1}"). (d) yMMMMd 259 — the ja/ko month-width residual.
- **Next step:** M4 — implement the same-day TIME range case for date+time skeletons (ICU fallbackFormat formatDatePlusTimeRange: date once + time range), then the root thin-space interval fallback, then the sw date+time comma. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.