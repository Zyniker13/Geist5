# Status

- **Current milestone:** M0 (Skeleton, data, and CI) — complete.
- **Last done:** M0 (`<commit>`): package `DateFormat` with the swift-tz dependency (pinned `exact: "0.1.1"`), `scripts/check.sh` (with `scripts/run-bounded.py`), `scripts/fetch-spec.sh`, `.github/workflows/ci.yml` (actions pinned to SHAs, `contents: read`), the vendored CLDR 49.1 data with `SOURCE.md` and `CHECKSUMS.json`, the table generator (`scripts/gen-tables.py` → `Sources/DateFormat/Generated/*.swift`), `scripts/make-fixtures.py` and its committed output (52416 ICU-made cases), and a harness that prints the pass count. Every case fails at first (the library formats nothing yet), so all 52416 are listed in `expected-failures.txt`. **Starting pass counts: 0/52416.** `scripts/check.sh` passes locally.
- **Next step:** M1 (Calendar fields and patterns), as `ROADMAP.md` describes it.
- **Blocked on:** nothing.

## Needs the Maintainer

- Nothing yet.

## Log

- 2026-12-27: repository set up with README, AGENTS, ROADMAP, and STATUS.
- 2026-12-27: M0 — package, swift-tz dependency, vendored CLDR 49.1 data, table generator, ICU fixture script and output (52416 cases), conformance harness, expected-failures list (all 52416), check.sh and CI. Starting pass counts 0/52416.