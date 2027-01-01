# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 27: the localized GMT offset's direction marks. `formatGMTOffset` now parses the locale's `hourFormat` half like ICU's `parseOffsetPattern`: the sign, ":", and the direction marks (U+200E/U+200F) that the Hebrew and Arabic hourFormats carry are literal text kept in the output. The short form (width 1–3) shows the minutes only when non-zero and drops the trailing direction mark; the long form (width 4+) keeps it. Hebrew "GMT-05:00‎‎" (long) and "GMT-5‎" (short) now match. Conformance: 503341/533988 cases pass (up from 502641), expected-failures.txt 30647. check.sh green.
- **Attempted and reverted:** the Um/Us/QH/QHm synthesized skeletons via the locale's `dateTimeFormats` join. It fixes ja/zh/ko/fr but regresses sw/pt/id/da (their fixtures use a comma while their vendored `dateTimeFormats` is `{1} {0}` — an ICU-vs-vendored-data divergence) and the fa Persian-calendar quarter cases. Reverted; recorded in `docs/decisions/0003-um-us-qh-qhm-synthesized-skeletons.md`. The skeletons stay expected failures until the `dateTimeFormats` source is reconciled with ICU's build.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons (blocked on the `dateTimeFormats` divergence above), and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.