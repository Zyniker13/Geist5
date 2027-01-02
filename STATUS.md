# Status

- **Current milestone:** M4 (Intervals and relative times) — in progress.
- **Last done:** M4 step 4: the library's relative-time formatting (`Sources/DateFormat/RelativeFormatter.swift`), following ICU's `RelativeDateTimeFormatter` (icu4c `reldatefmt.cpp`). The style (long/short/narrow) selects the CLDR field type suffix ("", "-short", "-narrow"); the words form uses the `relative-type-<offset>` word for offsets -2…2 ("yesterday"/"today"/"tomorrow"/"last week"); the numeric form uses the `relativeTime-type-<past/future>` `relativeTimePattern-count-<plural>` with `{0}` replaced by the count and the plural category from `PluralRules.category`. Added the public `DateFormat.formatRelative(offset:unit:style:numeric:)` and the fixture generator `scripts/gen-relative-fixtures.c`. Verified against the ICU4C C generator: en/ru day/year/week/month across styles and offsets — every case matches ICU exactly. Also (step 3) the CLDR plural rule evaluator (`PluralRules.swift`), verified against ICU's PluralRules for en/ru/pl/ar/cs/fr/hi/ja. Full suite green (533988/533988), expected-failures.txt EMPTY.
- **Next step:** M4 — generate the interval and relative-time fixtures into the conformance suite and wire the harness (the interval and relative-time library formatting is done and verified against ICU; the fixtures need to be added to `Tests/Conformance/` and the harness extended to run them). Done when every interval and relative-time fixture passes and expected-failures.txt is empty.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.