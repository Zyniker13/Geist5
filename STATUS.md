# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 13: the interval width adjustment inserts letters, never replaces runs. (Steps 6–12 see docs/LOG.md.) (Step 12, `6fa63be`) the genIntervalPattern field-letter prepend (exact-key form), +646. (Step 13, `8a82e1a`) ICU's `adjustFieldWidth` only INSERTS letters (target width − best match width, when positive); the library's replace-every-run version wrongly widened a NUMERIC month run (cs yMMMd "d.–d. M. y") to the name under yMMMMd. Rewrote to insert-only. +118. Conformance: **572717/574860 cases pass**, **2143 M4 failures listed** (2091 interval, 52 relative), 0 harness errors, CI green.
- **Investigated, not fixed (do NOT re-derive):** the loose field-class best-match (`bestMatchSkeletonIntervalPattern`) must NOT be used for the extended-skeleton prepend — it mismatches "yGyMMM" against "GyM" and regressed 1068 cases; only the EXACT key match on the extended skeleton is safe (landed). The ar GyMMM month-difference case is protected by the `skeletonContains` guard.
- **Failure analysis (interval, 2091):** the clusters are (a) time-only hm/Hm/hms/Hms across root/fa/sw/pt/da/fi/id/bg (~42 each) — the sw/pt/da date+time comma (ICU does NOT use the locale's dateTimeFormats there; unresolved) and the root thin-space fallback (root has no intervalFormatFallback; ICU built-in "{0}\u2009–\u2009{1}"). (b) yMdhm residuals in the same locale set. (c) yMMMMd cs/ja/ko — the month-width residual: cs ICU gives the numeric "1." (width 1) where the library gives "01." (width 2); ja/ko ICU gives "1月"/"1월" (width 1) where the library gives "01月"/"01월" (width 2) — the month at width 4 in these locales formats as a 2-digit numeric, but ICU keeps it at width 1. (d) yMMMMd/root, yMMMd/root, yMd/root, GyMMM/root, yQQQ/root — root has no intervalFormats data at all (ICU built-in defaults).
- **Next step:** M4 — the yMMMMd cs/ja/ko month-width residual (the month at width 4 must stay at the locale's yMMMd month width, not widen to a 2-digit numeric), then the root thin-space/built-in-default interval fallback, then the sw/pt/da date+time comma. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.