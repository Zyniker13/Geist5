# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 28: the root locale's date-time combining patterns. The vendored root `ca-gregorian.json` was missing the `dateTimeFormats` style patterns (CLDR aliases them to the generic calendar's "{1} {0}" space); added them, so the root `full`/`long`/`medium`/`short` date-time styles now join the date and time with a space ("1970 M01 1 00:00:00") instead of falling back to the comma. Conformance: 504685/533988 cases pass (up from 503341), expected-failures.txt 29303. check.sh green.
- **Attempted and reverted:** the Um/Us/QH/QHm synthesized skeletons via the locale's `dateTimeFormats` join. It fixes ja/zh/ko/fr but regresses sw/pt/id/da (their fixtures use a comma while their vendored `dateTimeFormats` is `{1} {0}` — an ICU-vs-vendored-data divergence) and the fa Persian-calendar quarter cases. Reverted; recorded in `docs/decisions/0003-um-us-qh-qhm-synthesized-skeletons.md`. The skeletons stay expected failures until the `dateTimeFormats` source is reconciled with ICU's build.
- **Next step:** M3 — the residual failures: the fa/th Persian/Buddhist calendars (14537 cases), the Um/Us/QH/QHm skeletons (blocked on the `dateTimeFormats` divergence above), and the remaining scattered cases. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.