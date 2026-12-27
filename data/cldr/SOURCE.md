# CLDR data source

This directory holds the CLDR 49.1 data swift-date-format formats from. The
data is vendored from the `cldr-json` npm packages at the pinned release, with
the Unicode License v3.

## Release

- **CLDR release:** 49.1 (the release swift-messageformat pins).
- **Packages:** `cldr-core` 49.1.0, `cldr-dates-full` 49.1.0,
  `cldr-numbers-full` 49.1.0. The Gregorian calendar data the ROADMAP names as
  `cldr-cal-gregorian-full` is carried by `cldr-dates-full` (the npm package of
  that name does not exist); `data/cldr/main/<locale>/ca-gregorian.json` holds
  it.
- **License:** Unicode License v3 (`LICENSE.core`, `LICENSE.dates`,
  `LICENSE.numbers`).

## Files

- `likelySubtags.json`, `parentLocales.json`, `numberingSystems.json`,
  `metaZones.json` — from `cldr-core/supplemental/`.
- `main/<locale>/ca-gregorian.json` — Gregorian calendar date/time formats,
  skeletons, months, days, eras, day periods (from `cldr-dates-full`).
- `main/<locale>/ca-generic.json` — generic (non-Gregorian) calendar formats
  (from `cldr-dates-full`).
- `main/<locale>/dateFields.json` — date field names (from `cldr-dates-full`).
- `main/<locale>/timeZoneNames.json` — time zone names (from
  `cldr-dates-full`).

## Locales

The library formats for every locale in the release, but the vendored data
covers the locales the fixtures exercise plus the common coverage locales:
ar, bg, ca, cs, da, de, el, en, en-GB, en-IN, es, fi, fr, hr, hi, hu, id, it,
ja, ko, ms, my, nb, nl, pl, pt, ro, ru, sr, sv, th, tr, uk, vi, zh, and root.
(`root` is the fallback locale.) Adding a locale means copying its
`cldr-dates-full/main/<locale>/` directory here and regenerating the tables.

## Checksums

`CHECKSUMS.json` lists the SHA-256 (truncated to 16 hex characters) of every
vendored JSON file, so a change to the data is detectable.

## Time zone data

Time zone offsets, abbreviations, and DST come from swift-tz
(`https://github.com/BITS-Freeware/swift-tz`, pinned `exact: "0.1.1"`), not
from this directory. Its time zone data version is recorded in the fixture's
`_meta` alongside the CLDR release.