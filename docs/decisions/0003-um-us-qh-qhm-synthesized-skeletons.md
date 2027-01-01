# 0003: the Um/Us/QH/QHm synthesized skeletons

## Context

The conformance fixtures include the year/quarter-plus-time skeletons `Um`,
`Ums`, `Us`, `QH`, `QHm` (and the all-date `yQGy`), which have no
`availableFormats` match. ICU's `DateTimePatternGenerator` synthesizes them
with `getBestAppending`: it builds the date part and the time part separately
and joins them with the locale's `dateTimeFormats` pattern (`{1}, {0}` or
`{1} {0}`), taking each time field's width from the locale's `availableFormats`
(`Hm` → `HH:mm` in en/de/fr/zh, `H:mm` in ja/ru/es).

The library's `synthesizeYearQuarter` joined the parts with a hard-coded comma,
which matches en/de/ru/es but not the space-separator locales (ja/zh/ko/fr).
Reading the join separator from the vendored `dateTimeFormats` instead fixes
those, but it regresses sw/pt/id/da: their fixtures use a comma ("1970, 0",
"1, 00") while their vendored `dateTimeFormats` is `{1} {0}` (space). ICU 79.1
clearly joins those with a comma, so the vendored `cldr-dates-full` data and
ICU's build diverge on the `dateTimeFormats` separator for those locales — the
same class of divergence as the British/Irish metazone standard names
(decision 0002).

## Decision

Leave `synthesizeYearQuarter`'s comma join as it is and keep the `Um`/`Us`/
`QH`/`QHm` skeletons as expected failures. The `dateTimeFormats`-based join was
tried and reverted: it is a net regression (it fixes ja/zh/ko/fr but breaks
sw/pt/id/da, and the fa Persian-calendar quarter cases), and the correct
separator for the divergent locales cannot be determined from the vendored
data. Reconciling the `dateTimeFormats` source with ICU's build is the proper
future fix and would be recorded here.

## Consequences

- The `Um`/`Us`/`QH`/`QHm`/`yQGy` skeletons stay in `expected-failures.txt`
  until the `dateTimeFormats` source is reconciled with ICU's build.
- The `yQGy` quarter-word localization (decision in step 23) is unaffected and
  stays.