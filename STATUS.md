# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 14: the interval width adjustment inserts only when the run equals the skeleton width. (Steps 6–13 see docs/LOG.md.) (Step 13, `8a82e1a`) the insert-only width adjustment, +118. (Step 14, `5e1096c`) ICU's `adjustFieldWidth` inserts only when the pattern's run EQUALS the best match skeleton's field count (`fieldCount == count`) AND the target is wider; the step-13 version used the skeleton width as the base unconditionally, so cs yMMMd "d.–d. M. y" (month run 1) under the yMMMd skeleton (month width 3) wrongly inserted, giving "01." where ICU keeps "1.". Added the `fieldCount == count` guard. +99. Conformance: **572816/574860 cases pass**, **2044 M4 failures listed** (2002 interval, 52 relative), 0 harness errors, CI green.
- **Investigated, not fixed (do NOT re-derive):** the loose field-class best-match (`bestMatchSkeletonIntervalPattern`) must NOT be used for the extended-skeleton prepend — it mismatches "yGyMMM" against "GyM" and regressed 1068 cases; only the EXACT key match on the extended skeleton is safe (landed). The ar GyMMM month-difference case is protected by the `skeletonContains` guard.
- **Failure analysis (interval, 2002):** the clusters are (a) time-only hm/Hm/hms/Hms across root/fa/sw/pt/da/fi/id/bg (~42 each) — the sw/pt/da date+time comma (ICU does NOT use the locale's dateTimeFormats there; unresolved) and the root thin-space fallback (root has no intervalFormatFallback; ICU built-in "{0}\u2009–\u2009{1}"). (b) yMdhm residuals in the same locale set. (c) yMMMMd/root, yMMMd/root, yMd/root, GyMMM/root, yQQQ/root — root has no intervalFormats data at all (ICU built-in defaults).
- **Next step:** M4 — the root built-in-default interval fallback (root has no intervalFormats; ICU uses built-in defaults incl. the thin-space "{0}\u2009–\u2009{1}" fallback), then the sw/pt/da date+time comma. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.