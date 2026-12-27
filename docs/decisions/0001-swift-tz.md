# 0001: swift-tz for time zone data

## Context

swift-date-format needs time zone offsets, abbreviations, and DST at any
instant, for every locale, on macOS, iOS, and Linux, with identical results on
every platform. Foundation's `TimeZone` and `DateFormatter` differ between
platforms and are ruled out by the ROADMAP. ICU is also ruled out. The data
must come from one pinned source.

## Decision

Use BITS-Freeware/swift-tz (`https://github.com/BITS-Freeware/swift-tz`,
products `TZ` and `TZData`), pinned `exact: "0.1.1"`, for offsets,
abbreviations, and DST at any instant. It is the one dependency outside the
Swift standard library and Foundation.

## Consequences

- The library reads time zone rules from swift-tz's database instead of
  Foundation's, so results are identical on every platform.
- swift-tz is pinned to an exact version; updating it is a deliberate change
  recorded here.
- swift-tz's own time zone data version must be recorded alongside the CLDR
  release in the fixture's `_meta` (ROADMAP M0).
