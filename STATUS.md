# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 8: the best-match-skeleton interval pattern lookup. (Step 6, `861d5ff`) the date+time interval fallback (time-only skeleton + DATE greatest-difference → full date+time via yMd + dateTimeFormats SHORT combining + intervalFormatFallback), +5040. (Step 7, `8f58822`) fa/th ca=gregory, +784. (Step 8, `8bbad3f`) the best-match-skeleton interval pattern lookup (ICU genIntervalPattern + adjustFieldWidth: a skeleton with no intervalFormats uses the best match skeleton's interval pattern with the field widths adjusted), +781 (yMMMMd ar/he/hi/zh/ru/de/en; ja/ko still differ — the month at width 4 carries the 月/월 literal). Conformance: **569802/574860 cases pass**, **5058 M4 failures listed** (5006 interval, 52 relative), 0 harness errors, CI green.
- **Failure analysis (interval, 5006):** the clusters are (a) yMdhm 2184 — the composite skeleton (y+M+d+h+m); ICU getBestPattern synthesizes "M/d/y, h:mm a" (the yMd date part + the hm time part + the dateTimeFormats combining); the library's bestPatternForSkeleton returns "yMdhm" (no match), so the single-date and interval forms are wrong; the fix reuses the dateDateTimePattern mechanism in a new formatSkeleton synthesizeDateTime path (a core change, but it fires only when the skeleton has both date and time fields AND no availableFormat matches, so the passing M1/M2 cases are unaffected). (b) time-only Hm/hm/hms/Hms 1745 — partially fixed by the date+time fallback; the remainder are locale-specific. (c) Md 688 — mostly root (no intervalFormatFallback in the vendored data; ICU uses a built-in thin-space "{0}\u2009–\u2009{1}"). (d) yMMMMd 259 — the ja/ko month-width residual.
- **Next step:** M4 — implement the formatSkeleton synthesizeDateTime path (date+time composite synthesis, fixes yMdhm 2184), then the root thin-space fallback, then the time-only locale-specific patterns. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.