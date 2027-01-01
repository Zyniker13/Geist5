# 0002: the British and Irish metazone standard names

## Context

The conformance fixtures are produced by ICU 79.1 (CLDR 49.1). The vendored
`timeZoneNames.json` comes from the `cldr-dates-full` npm package at the same
CLDR release. For the `British` and `Irish` metazones the two sources disagree:

- The CLDR XML (`common/main/<lang>.xml`, release-49) gives `British` and
  `Irish` only a `<generic>` (draft="contributed") and a `<daylight>` — no
  `<standard>`.
- The ICU build (`icu4c/source/data/zone/<lang>.txt`, `meta:British` /
  `meta:Irish`) carries only `ld` and `lg` — no `ls` (long standard).
- The `cldr-dates-full` npm package adds a `standard` for both metazones in
  every locale — the locale's GMT metazone standard name (de "Mittlere
  Greenwich-Zeit", fr "heure moyenne de Greenwich", ar "توقيت غرينتش", …).

ICU's `TimeZone::getDisplayName` resolves the zone name, then the metazone name
by DST type, and falls back to the localized GMT when the name is empty. Because
ICU's `British`/`Irish` metazones have no long-standard name, ICU renders
Europe/London and Europe/Dublin with the localized GMT ("GMT+00:00",
"غرينتش+00:00", …) even in winter. The library, reading the npm package's
`standard`, renders the metazone standard name instead and disagrees with the
fixture for those zones (about 1242 London/Dublin cases carry a zone name in the
expected output).

## Decision

Treat the npm package's `British`/`Irish` `standard` as the divergence it is and
do not let it mask the ICU behaviour the fixtures encode. The library keeps
reading the vendored CLDR data unchanged (the data is not edited), and the
London/Dublin metazone-standard cases stay listed in `expected-failures.txt`
until a later milestone reconciles the zone-name source with ICU's build. This
is recorded so the discrepancy is not mistaken for a formatter bug.

## Consequences

- Europe/London and Europe/Dublin `z`/`zzzz`/`v` cases whose expected output is
  the localized GMT remain expected failures while the vendored data carries the
  British/Irish standard name.
- Reconciling the source (vendoring ICU's transformed zone data, or dropping the
  npm package's British/Irish `standard`) is a deliberate future change that
  would be recorded here.