# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 12: the genIntervalPattern field-letter prepend (exact-key form). (Steps 6–11 see docs/LOG.md.) (Step 12, `6fa63be`) when the skeleton (or its best match) has no interval pattern for the greatest-difference field AND the field is NOT already in the skeleton, ICU prepends the field's letter and looks up the EXTENDED skeleton's interval pattern (en Md + year diff → "yMd"["y"] = "M/d/y – M/d/y" → "1/1/1970 – 1/1/1971"). EXACT key match only — the loose field-class best-match mismatches extended skeletons ("yGyMMM" vs "GyM") and regressed 1068 cases (reverted, recorded below). +646. Conformance: **572599/574860 cases pass**, **2261 M4 failures listed** (2209 interval, 52 relative), 0 harness errors, CI green.
- **Investigated, not fixed (do NOT re-derive):** the loose field-class best-match (`bestMatchSkeletonIntervalPattern`) must NOT be used for the extended-skeleton prepend — it mismatches "yGyMMM" against "GyM" and regresses 1068 cases; only the EXACT key match on the extended skeleton is safe (landed). The ar GyMMM month-difference case is protected by the `skeletonContains` guard (a skeleton carrying the field must not prepend).
- **Failure analysis (interval, 2209):** the clusters are (a) time-only hm/Hm/hms/Hms across root/fa/sw/pt/da/fi/id/bg (~42 each) — the sw/pt/da date+time comma (ICU does NOT use the locale's dateTimeFormats there; unresolved) and the root thin-space fallback (root has no intervalFormatFallback; ICU built-in "{0}\u2009–\u2009{1}"). (b) yMdhm residuals in the same locale set. (c) yMMMMd cs/hr/it/sr — ICU uses a NUMERIC month ("1.–2. 1. 1970", "01–02 gennaio") where the library uses the month NAME; the cs/it/sr yMMMd interval "d" patterns use numeric M and the width adjustment must not convert numeric to name. (d) yMMMMd ja/ko — the month-width doubling (the ja/ko month at width 4 carries the 月/월 literal). (e) yMMMMd/root, yMMMd/root, yMd/root, GyMMM/root, yQQQ/root — root has no intervalFormats data at all (ICU built-in defaults).
- **Next step:** M4 — the yMMMMd cs/hr/it/sr numeric-month width rule (do not convert numeric to name when the locale's yMMMd interval pattern uses numeric M), then the root thin-space/built-in-default interval fallback, then the ja/ko month-width. Done when expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.