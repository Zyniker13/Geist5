# Status

- **Current milestone:** M2 (Locale data and week data) — in progress.
- **Last done:** M2 step 1: locale date data wired (month/day/era names from the generated CLDR tables, stand-alone month and day names for the `L`/`c` fields), locale week data wired (firstDay/minDays from the territory's CLDR week data, with likely-subtag expansion for language-only locales and the `root` locale special case), swift-tz wired for real time zone offsets (the harness now formats with the zone's actual offset, not UTC), weekday `E`/`c` field widths corrected to match LDML (E gives names at every width; c gives a 1-based number at widths 1–2 and names at 3–5), and the week-of-year algorithm rewritten to ICU's rule (the week belongs to the latest year with at least minDays of its days). Conformance: 172747/533988 cases pass, expected-failures.txt pruned to 361241. check.sh green.
- **Next step:** M2 done-when — every locale's month/weekday names proven, plural samples proven for every locale, test functions made opt-in, and gen-tables.py fully replacing any file reads at run time. Then M3.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.