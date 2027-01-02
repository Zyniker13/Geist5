#!/usr/bin/env python3
"""Generate Sources/DateFormat/Generated/*.swift from the vendored CLDR data
under data/cldr/. Run locally; needs only the Python standard library.

The generated files carry the CLDR tables as Swift string literals decoded at
first use via JSONSerialization (never large typed array or dictionary
literals — see AGENTS.md). The library reads no file at run time.

Inputs (pinned, vendored):
  data/cldr/likelySubtags.json, parentLocales.json, numberingSystems.json,
  metaZones.json                                (cldr-core supplemental)
  data/cldr/main/<locale>/ca-gregorian.json     (date/time formats, skeletons)
  data/cldr/main/<locale>/ca-generic.json       (generic calendar formats)
  data/cldr/main/<locale>/dateFields.json       (date field names)
  data/cldr/main/<locale>/timeZoneNames.json    (time zone names)

Output: Sources/DateFormat/Generated/*.swift

Usage: python3 scripts/gen-tables.py [--check]
  --check  regenerate into a scratch folder and fail (exit 1) on any
           difference from the committed files; otherwise write in place.
"""

import argparse
import hashlib
import json
import os
import shutil
import sys
import tempfile

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(REPO, "data", "cldr")
OUT = os.path.join(REPO, "Sources", "DateFormat", "Generated")
MAIN = os.path.join(DATA, "main")

# The locales the fixtures exercise plus the common coverage locales (see
# data/cldr/SOURCE.md). The library formats for every locale in the release;
# the vendored data covers these.
LOCALES = [
    "ar", "bg", "ca", "cs", "da", "de", "el", "en", "en-GB", "en-IN", "es",
    "fa", "fi", "fr", "he", "hr", "hi", "hu", "id", "it", "ja", "ko", "ms",
    "my", "nb", "nl", "pl", "pt", "ro", "ru", "sr", "sv", "sw", "th", "tr",
    "uk", "vi", "zh", "root",
]

LINE_WIDTH = 100


def escape_for_swift(s: str) -> str:
    """Escape a string for a Swift triple-quoted string literal."""
    out = []
    for ch in s:
        if ch == "\\":
            out.append("\\\\")
        elif ch == "\n":
            out.append("\\n")
        elif ch == "\r":
            out.append("\\r")
        elif ch == "\t":
            out.append("\\t")
        elif ord(ch) < 0x20:
            out.append(f"\\u{{{ord(ch):04X}}}")
        else:
            out.append(ch)
    return "".join(out)


def chunk_json(json_str: str, chunk_size: int = 4000):
    """Split a JSON string into chunks, breaking after a top-level comma so
    each chunk is a standalone fragment of the serialized JSON."""
    chunks = []
    i = 0
    n = len(json_str)
    while i < n:
        end = min(i + chunk_size, n)
        if end < n:
            last_comma = json_str.rfind(",", max(i, end - 200), end)
            if last_comma > i:
                end = last_comma + 1
        chunks.append(json_str[i:end])
        i = end
    return chunks


def write_table_file(path, header, enum_name, tables):
    """Write one generated Swift file: file-scope string constants plus an
    enum namespace with the decoded static tables."""
    lines = [header, "", "import Foundation", ""]

    decoded = []
    for name, json_str in tables:
        chunks = chunk_json(json_str)
        refs = []
        for ci, chunk in enumerate(chunks):
            const_name = f"_data_{name}_{ci}"
            lines.append(f"private let {const_name}: String = \"\"\"")
            lines.append(escape_for_swift(chunk))
            lines.append('"""')
            lines.append("")
            refs.append(const_name)
        decoded.append((name, refs))

    lines.append(f"enum {enum_name} {{")
    lines.append("")
    for name, refs in decoded:
        lines.append(f"  /// The decoded {name} table.")
        lines.append(f"  static let {name}: [String: Any] = decode([{', '.join(refs)}])")
        lines.append("")
    lines.append("  /// Concatenate the chunks and decode as JSON.")
    lines.append("  private static func decode(_ parts: [String]) -> [String: Any] {")
    lines.append("    let json = parts.joined()")
    lines.append("    guard let data = json.data(using: .utf8),")
    lines.append("      let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {")
    lines.append('      preconditionFailure("Generated table failed to decode")')
    lines.append("    }")
    lines.append("    return obj")
    lines.append("  }")
    lines.append("}")

    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def load_json(*parts):
    with open(os.path.join(*parts)) as f:
        return json.load(f)


def compact(obj) -> str:
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":"))


def generate(out_dir):
    """Write every generated file into out_dir."""
    os.makedirs(out_dir, exist_ok=True)

    # Supplemental tables.
    likely = load_json(DATA, "likelySubtags.json")["supplemental"]["likelySubtags"]
    parents = load_json(DATA, "parentLocales.json")["supplemental"]["parentLocales"]["parentLocale"]
    numbering = load_json(DATA, "numberingSystems.json")["supplemental"]["numberingSystems"]
    meta_zones = load_json(DATA, "metaZones.json")["supplemental"]["metaZones"]
    week = load_json(DATA, "weekData.json")["supplemental"]["weekData"]
    # M3: the zone->country mapping and primary zones (for the `v` field's
    # country/exemplar fallback), and the territory display names per locale.
    zone_countries = load_json(DATA, "zoneCountries.json")
    # M3: the day-period rule sets (the `B` flexible day period's hour ranges).
    day_period_rules = load_json(DATA, "dayPeriods.json")["supplemental"]["dayPeriodRuleSet"]
    # M4: the CLDR cardinal plural rules (the relative-time plural forms).
    plurals = load_json(DATA, "plurals.json")["supplemental"]
    write_table_file(
        os.path.join(out_dir, "SupplementalTables.swift"),
        "// SupplementalTables.swift — Generated by scripts/gen-tables.py. Do not edit.\n"
        "// CLDR 49.1 likely subtags, parent locales, numbering systems, metazones,\n"
        "// week data (firstDay, minDays), zone countries, territory display\n"
        "// names, day-period rule sets, and cardinal plural rules as JSON string\n"
        "// literals, decoded at first use via JSONSerialization.",
        "GeneratedSupplemental",
        [
            ("likelySubtags", compact(likely)),
            ("parentLocales", compact(parents)),
            ("numberingSystems", compact(numbering)),
            ("metaZones", compact(meta_zones)),
            ("weekData", compact(week)),
            ("zoneCountries", compact(zone_countries)),
            ("dayPeriodRules", compact(day_period_rules)),
            ("plurals", compact(plurals)),
        ],
    )

    # Per-locale date data, in batches.
    batch_size = 6
    for batch_start in range(0, len(LOCALES), batch_size):
        batch = LOCALES[batch_start : batch_start + batch_size]
        batch_idx = batch_start // batch_size
        batch_name = f"DateData{batch_idx:02d}"
        locale_data = {}
        for loc in batch:
            loc_dir = os.path.join(MAIN, loc)
            if not os.path.isdir(loc_dir):
                continue
            entry = {}
            greg_path = os.path.join(loc_dir, "ca-gregorian.json")
            if os.path.exists(greg_path):
                entry["gregorian"] = load_json(greg_path)["main"][loc]["dates"]["calendars"]["gregorian"]
            generic_path = os.path.join(loc_dir, "ca-generic.json")
            if os.path.exists(generic_path):
                entry["generic"] = load_json(generic_path)["main"][loc]["dates"]["calendars"].get("generic", {})
            fields_path = os.path.join(loc_dir, "dateFields.json")
            if os.path.exists(fields_path):
                entry["dateFields"] = load_json(fields_path)["main"][loc]["dates"]
            tz_path = os.path.join(loc_dir, "timeZoneNames.json")
            if os.path.exists(tz_path):
                entry["timeZoneNames"] = load_json(tz_path)["main"][loc]["dates"]["timeZoneNames"]
            # M2: the locale's default numbering system, for digit conversion.
            numbers_path = os.path.join(loc_dir, "numbers.json")
            if os.path.exists(numbers_path):
                numbers = load_json(numbers_path)["main"][loc]["numbers"]
                entry["defaultNumberingSystem"] = numbers.get("defaultNumberingSystem", "latn")
            # M3: the locale's territory display names, for the `v` field's
            # country/exemplar fallback.
            terr_path = os.path.join(loc_dir, "territories.json")
            if os.path.exists(terr_path):
                entry["territories"] = load_json(terr_path)["main"][loc]["localeDisplayNames"]["territories"]
            locale_data[loc] = entry
        write_table_file(
            os.path.join(out_dir, f"{batch_name}.swift"),
            f"// {batch_name}.swift — Generated by scripts/gen-tables.py. Do not edit.\n"
            f"// CLDR 49.1 date data for locales {batch[0]}..{batch[-1]} as JSON\n"
            f"// string literals, decoded at first use via JSONSerialization.",
            f"Generated{batch_name}",
            [(f"locales{batch_start:06d}", compact(locale_data))],
        )


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument(
        "--check",
        action="store_true",
        help="regenerate into a scratch folder and fail on any difference",
    )
    args = ap.parse_args()

    if args.check:
        scratch = tempfile.mkdtemp(prefix="gen-tables-")
        try:
            generate(scratch)
            committed = sorted(os.listdir(OUT)) if os.path.isdir(OUT) else []
            fresh = sorted(os.listdir(scratch))
            if committed != fresh:
                print("gen-tables: file list differs", file=sys.stderr)
                print("  committed:", committed, file=sys.stderr)
                print("  fresh:    ", fresh, file=sys.stderr)
                return 1
            for name in committed:
                a = open(os.path.join(OUT, name), "rb").read()
                b = open(os.path.join(scratch, name), "rb").read()
                if a != b:
                    print(f"gen-tables: {name} differs from the committed copy", file=sys.stderr)
                    return 1
            print("gen-tables: committed tables are up to date")
            return 0
        finally:
            shutil.rmtree(scratch, ignore_errors=True)

    generate(OUT)
    print(f"gen-tables: wrote {len(os.listdir(OUT))} files to {OUT}")
    return 0


if __name__ == "__main__":
    sys.exit(main())