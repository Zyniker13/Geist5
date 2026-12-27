# Roadmap

Goal: `swift-date-format` 0.1.0 is a Swift library (5.10+, macOS 13+, iOS 16+, and Linux) that formats dates, times, intervals, relative times, and time zone names for every locale in one pinned CLDR release, exactly as LDML Part 4 defines it, with identical results on every platform.

Fixed choices:
- Swift Package Manager only, with one library product, `DateFormat`, and an MIT license.
- One dependency: BITS-Freeware/swift-tz (`https://github.com/BITS-Freeware/swift-tz`, products `TZ` and `TZData`), pinned `exact: "0.1.1"`, for offsets, abbreviations, and DST at any instant. Record the choice in `docs/decisions/0001-swift-tz.md`. Nothing else outside the Swift standard library and Foundation: no `DateFormatter`, `Calendar`, `TimeZone`, or `Locale` from Foundation in the library (they differ between platforms), no ICU, and no CoreFoundation.
- The specification is UTS #35 (LDML) Part 4, Dates, at the version that matches the pinned CLDR release, plus the parts of Part 1 (locale inheritance, `-u-` extensions `ca`, `nu`, `hc`, and `fw`) and Part 3 (numbering systems) it uses. Write what you need in `docs/SPEC.md` in your own words, and cite sections by number. Unicode's terms of use don't allow a public copy of the text: `scripts/fetch-spec.sh` downloads it into a git-ignored `.spec/` folder.
- The data is CLDR 49.1, the release swift-messageformat pins, from the `cldr-json` packages (`cldr-core`, `cldr-dates-full`, `cldr-numbers-full`, `cldr-cal-gregorian-full`, and the `timeZoneNames` and `metaZones` data), vendored under `data/cldr/` with `SOURCE.md` naming the release, the files, their checksums, and the Unicode License v3. Generate the tables as string literals decoded at first use, never as large typed literals.
- Calendar: the proleptic Gregorian calendar in 0.1.0, with the `ca` extension accepted only for `gregory` and `iso8601`. Other calendars come after 0.1.0, and asking for one gives a clear "unsupported calendar" error, never a wrong result.
- The public API takes an instant (seconds and nanoseconds since 1970 UTC, or a year, month, day, and time) and a time zone name, never a Foundation `Date` alone; a convenience for `Date` may wrap it.
- `scripts/check.sh` runs exactly what CI runs (`ubuntu-latest` and `macos-latest`, free on public repositories). It runs `swift test` through `scripts/run-bounded.py`.

Oracles:
- **ICU-made fixtures.** `scripts/make-fixtures.py` (run locally only, with PyICU at the ICU release whose CLDR is 49.1; record both versions and the ICU time zone data version in the fixture's `_meta`) writes `Tests/Conformance/fixtures.json`: for at least 40 locales (all the CLDR "modern" coverage locales with distinct scripts and numbering systems, among them `ar`, `fa`, `he`, `hi`, `th`, `ja`, `zh`, `ko`, `ru`, `de`, `fr`, `es`, `en`, `en-GB`, `en-IN`, `sw`, and `my`), every date and time style, at least 60 skeletons, patterns with every field letter, intervals for every greatest difference, relative times in every unit and style, and every time zone format (`z`, `zzzz`, `v`, `vvvv`, `O`, `OOOO`, `V` to `VVVV`, `X` and `x` forms). Instants include leap days, year boundaries, years before 1 and after 9999 where patterns allow, DST transitions in several zones, and zones with historical offsets. Where ICU's time zone data and swift-tz's database differ for an instant, pick instants where they agree and say so in `_meta`.
- **The specification.** Each field letter, the skeleton matching algorithm (Part 4, "Matching Skeletons"), interval fallback, the time zone format fallback chain, `hc` and `j`/`J`/`C` handling, and locale inheritance are tests with their section in the name.
- **Differences.** A case where the library and ICU disagree is listed in `Tests/Conformance/differences.txt` only under a section of `docs/DIFFERENCES.md` that quotes the vendored data (path and key) or the specification (part and section) the library follows. Before writing one, look the data up. The harness fails on any mismatch the list doesn't name and on any listed case that matches.

Cases expected to fail for now are listed in `Tests/Conformance/expected-failures.txt`, one case and reason per line, and are never skipped silently. The harness fails on any failing case the list doesn't name, and on any listed case that passes, so the list only ever shrinks.

## M0: Skeleton, data, and CI
Package `DateFormat` with the swift-tz dependency, `scripts/check.sh` (with `scripts/run-bounded.py`), `scripts/fetch-spec.sh`, `.github/workflows/ci.yml` (actions pinned to SHAs, `contents: read`), the vendored CLDR data with `SOURCE.md`, the table generator, `scripts/make-fixtures.py` and its committed output, and a harness that prints the pass count. Every case fails at first, so list them all.
Done when: `scripts/check.sh` passes locally and on CI, and `STATUS.md` records the starting pass counts.

## M1: Calendar fields and patterns
Gregorian fields from an instant and a zone (era, year, extended and cyclic years where Gregorian defines them, quarter, month, week of year and month with the locale's first day and minimal days, day, day of year, weekday, period, hour in every cycle, minute, second, fractional seconds), pattern parsing with quoted literals, and every field letter's widths.
Done when: section-named tests cover each letter, and every fixture made from an explicit pattern passes.

## M2: Styles, skeletons, and numbering systems
The full, long, medium, and short date and time styles with their combining patterns (`atTime` included), skeleton matching with field-width adjustment and `appendItems`, the `hc` extension and `j`, `J`, and `C`, and digits in every numbering system the locale's data names.
Done when: every style and skeleton fixture passes for every locale.

## M3: Time zone names
Every time zone format with its full fallback chain: specific and generic names, metazones by date, the exemplar city, localized GMT with the locale's patterns, ISO 8601 forms, and `V` forms, using swift-tz for offsets and DST.
Done when: every time zone fixture passes, including the DST-transition and historical-offset instants.

## M4: Intervals and relative times
Interval formats by greatest difference with the fallback pattern, and relative times (numeric and the "yesterday", "tomorrow" words, in every style) with plural rules from the CLDR data.
Done when: every interval and relative-time fixture passes, and `expected-failures.txt` is empty.

## M5: Limits, fuzzing, and performance
Input limits (pattern length, skeleton length, year range) with a test each, 100,000 seeded random patterns, skeletons, and instants that never crash or hang (recorded in `docs/FUZZ.md`), and release-mode numbers in `docs/PERF.md` against ICU through PyICU on the same machine.
Done when: the fuzz run is recorded with zero crashes and hangs, formatting with a cached formatter is no slower than ten times ICU, and first use of a locale loads its tables in under 50 ms.

## M6: Documentation and 0.1.0
README API guide (styles, skeletons, patterns, intervals, relative times, time zones, locales and extensions, errors) with every example run by a test, and `CHANGELOG.md`.
Done when: the tag is pushed on a commit whose CI is green on both platforms, `expected-failures.txt` is still empty, and every line in `differences.txt` falls under a sourced section. Then list "Move to BITS-Freeware" under Needs the Maintainer.
