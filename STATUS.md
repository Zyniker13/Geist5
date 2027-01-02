# Status

- **Current milestone:** M4 (Intervals and relative times) — next; M3 is complete.
- **Last done:** M3 step 45: the `v`-field (specific/exemplar zone name) now follows ICU's `tzgnames.cpp` `formatGenericNonLocationName` `useStandard` rule. When the zone's metazone is known at the instant and the zone uses standard time around it (no DST transition within 184 days, `kDstCheckRange`), ICU uses the metazone STANDARD name (daylight when the instant is in DST), rejecting a standard that equals the generic; otherwise it uses the metazone GENERIC name; it falls back to the generic location name and then the localized GMT. Added `TimeZones.usesStandardTime(zone:at:)` (swift-tz `transitions(inRange:to:)`, 184-day window, `isDST`) and rewrote `formatSpecificZone` to apply it. This fixed all 142 residual `v`-field zone skeletons (hi/ja/en-IN Asia/Kolkata+Asia/Tokyo `v`="IST"/"JST"; el Asia/Kolkata+Asia/Tokyo+Australia/Sydney+Europe/Berlin `Hmv` `vvvv`=the long standard at useStandard instants, the generic at DST instants, the location outside the metazone range). The en-GB Europe/London `v`="United Kingdom Time" (location) cases are preserved because the British metazone `_from` is 1971-10-31 (nil before it) and `useStandard`=false at the DST instants (generic absent for the short width). Conformance: **533988/533988 cases pass**, expected-failures.txt **EMPTY** (0). check.sh green.
- **Next step:** M4 — intervals and relative times. Done when every interval and relative-time fixture passes and expected-failures.txt is empty (already empty from M3).
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.