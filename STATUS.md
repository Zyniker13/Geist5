# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 7: the date+time interval fallback and the fa/th calendar fix. (Step 6, `861d5ff`) the date+time interval fallback: when the greatest-difference field is a DATE field and the skeleton is TIME-ONLY, ICU formats each end with the full date+time (the locale's yMd best pattern + the dateTimeFormats SHORT combining + the skeleton's time pattern, joined by the intervalFormatFallback) — fixed 5040 cases (en/de/fr/ja/zh/ko/ru/ar hm verified). (Step 7, `8f58822`) the fa/th M4 interval fixtures force ca=gregory (matching make-fixtures.py), fixing 784 more. Conformance: **569021/574860 cases pass**, **5839 M4 failures listed** (5787 interval, 52 relative), 0 harness errors, CI green.
- **Failure analysis (interval, 5787):** the clusters are (a) yMdhm 2184 — the composite skeleton (y+M+d+h+m) that ICU synthesizes as "M/d/y, h:mm a" via getBestPattern; the library's bestPatternForSkeleton returns "yMdhm" (no match), so the single-date and interval forms are wrong; needs a date+time synthesis in formatSkeleton (a core change, risky). (b) yMMMMd 1040 — the skeleton has NO intervalFormats, but ICU finds the best match skeleton yMMMd (which has them) and extends "MMM"→"MMMM" (ICU genIntervalPattern + adjustFieldWidth); the library falls to the fallback (full date both ends). (c) time-only Hm/hm/hms/Hms 1745 — partially fixed by the date+time fallback; the remainder are locale-specific. (d) Md 688 — mostly the root locale (no intervalFormatFallback in the vendored data; ICU uses a built-in thin-space "{0}\u2009–\u2009{1}").
- **Next step:** M4 — implement the best-match-skeleton interval pattern lookup (ICU getBestSkeleton + genIntervalPattern + adjustFieldWidth) for skeletons with no intervalFormats (fixes yMMMMd 1040 and helps yMMMd/yMd/GyMMM/yQQQ), then the yMdhm date+time synthesis, then the root thin-space fallback. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.