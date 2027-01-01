# Status

- **Current milestone:** M3 (Time zone names) — in progress (started from M2).
- **Last done:** M3 step 20: the time-plus-zone skeleton synthesis. When a skeleton has the zone field (`z`/`v`) and no availableFormats match (`hmz`, `Hmz`, `jmz`, `hmsz`), the matcher synthesizes a pattern: match the availableFormat for the skeleton's non-zone fields and append the zone field at the skeleton's zone width. English "12:00 AM UTC" (`hmz`), "00:00 UTC" (`Hmz`) now match. Conformance: 490973/533988 cases pass (up from 479891), expected-failures.txt 43015. check.sh green.
- **Next step:** M3 — the residual failures: the remaining synthesized skeletons (Um/Us/QH/QHm/yQGy year/quarter combinations), and the fa/th Persian/Buddhist calendars. Done when every fixture passes.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.
- 2026-12-31: M2 step 1 — locale date/week data wired, swift-tz offsets wired, weekday widths corrected, week-of-year algorithm rewritten to ICU's rule. 172747/533988 pass.