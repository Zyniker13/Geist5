#!/usr/bin/env python3
"""Generate data/cldr/zoneCountries.json from the tz database's zone1970.tab.

The file maps each IANA zone to its canonical country (the first country in its
zone1970.tab line) and records, per country, whether the zone is the country's primary
zone (ICU's ZoneMeta.getCanonicalCountry isPrimary: the country has a single canonical
zone, or the zone is listed in CLDR's primaryZones for that country).

Output shape:
  { "zone": {"<tzid>": "<CC>", ...},
    "primaryZones": {"<CC>": "<tzid>", ...},
    "singleZoneCountries": ["<CC>", ...] }
"""
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TAB = os.path.join(
    REPO,
    ".build", "checkouts", "swift-tz", "Sources", "TZData", "Resources",
    "zoneinfo", "zone1970.tab",
)
PRIMARY_ZONES = os.path.join(REPO, "data", "cldr", "primaryZones.json")
OUT = os.path.join(REPO, "data", "cldr", "zoneCountries.json")


def main():
    if not os.path.exists(TAB):
        print(f"zone1970.tab not found at {TAB}", file=sys.stderr)
        sys.exit(1)

    # zone -> canonical country (first country in the line).
    zone_country = {}
    # country -> set of zones.
    country_zones = {}
    with open(TAB) as f:
        for line in f:
            if line.startswith("#") or not line.strip():
                continue
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 3:
                continue
            countries = [c for c in parts[0].split(",") if c]
            zone = parts[2].strip()
            if not countries or not zone:
                continue
            country = countries[0]
            zone_country[zone] = country
            country_zones.setdefault(country, set()).add(zone)

    # primaryZones: country -> primary zone (CLDR supplemental).
    primary_zones = {}
    if os.path.exists(PRIMARY_ZONES):
        pz = json.load(open(PRIMARY_ZONES))
        sup = pz.get("supplemental", {}).get("primaryZones", pz)
        if isinstance(sup, dict):
            primary_zones = {k: v for k, v in sup.items() if isinstance(v, str)}

    # singleZoneCountries: countries with exactly one canonical zone.
    single_zone_countries = sorted(c for c, zs in country_zones.items() if len(zs) <= 1)

    result = {
        "zone": zone_country,
        "primaryZones": primary_zones,
        "singleZoneCountries": single_zone_countries,
    }
    with open(OUT, "w") as f:
        json.dump(result, f, ensure_ascii=False, sort_keys=True, separators=(",", ":"))
    print(f"wrote {OUT}: {len(zone_country)} zones, "
          f"{len(primary_zones)} primaryZones, "
          f"{len(single_zone_countries)} single-zone countries")


if __name__ == "__main__":
    main()