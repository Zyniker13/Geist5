#!/usr/bin/env python3
"""Generate the M4 interval and relative-time fixtures (ROADMAP M4).

Local only: needs the ICU4C C generators (scripts/gen-interval-fixtures.c and
scripts/gen-relative-fixtures.c), built against the system ICU4C at the release
whose CLDR is 49.1 (ICU 79.1 / Unicode 18.0 — recorded in the fixture's _meta
and in SOURCE.md).

The interval fixtures cover the greatest-difference skeletons (the date and
time skeletons) at interval pairs that exercise the same-day, same-month,
same-year, and multi-year greatest differences, plus the time ranges. The
relative-time fixtures cover the numeric and words forms across the styles
(long/short/narrow) and the units (year/quarter/month/week/day/hour/minute/
second) at offsets that exercise the plural categories and the yesterday/
tomorrow words.

The output is appended to Tests/Conformance/fixtures.json as cases with
kind="interval" and kind="relative". The harness runs them through the
library's IntervalFormatter and RelativeFormatter.

Usage: python3 scripts/make-m4-fixtures.py
"""

import json
import os
import subprocess
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FIXTURES = os.path.join(REPO, "Tests", "Conformance", "fixtures.json")
SCRIPTS = os.path.join(REPO, "scripts")
ICU_INCLUDE = "/opt/homebrew/opt/icu4c@79/include"
ICU_LIB = "/opt/homebrew/opt/icu4c@79/lib"

# The locales the ROADMAP names (the same set as make-fixtures.py).
LOCALES = [
    "ar", "fa", "he", "hi", "th", "ja", "zh", "ko", "ru", "de", "fr", "es",
    "en", "en-GB", "en-IN", "sw", "my", "it", "pt", "nl", "pl", "tr", "uk",
    "sv", "da", "nb", "fi", "cs", "el", "hu", "ro", "vi", "id", "ms", "ca",
    "hr", "sr", "bg", "root",
]

# The time zones (the same set as make-fixtures.py).
TIME_ZONES = [
    "Etc/UTC",
    "America/New_York",
    "Europe/London",
    "Europe/Berlin",
    "Asia/Tokyo",
    "Australia/Sydney",
    "Asia/Kolkata",
]

# The interval pairs (from, to) in seconds since 1970, exercising the
# greatest-difference fields: same day (time range), same day+1 (day range),
# same week, same month, same year, multi-year, and the DST spring-forward.
INTERVAL_PAIRS = [
    (0, 3600),            # same day, 1 hour (time range)
    (0, 86400),           # same day+1 (day range)
    (0, 604800),          # same week (day range)
    (0, 2592000),         # same month (day range)
    (0, 31536000),        # same year (year range)
    (0, 94608000),        # multi-year (year range)
    (951782400, 951868800),  # leap day to next day
    (1710055800, 1710063000),  # DST spring forward
]

# The interval skeletons (date and time).
INTERVAL_SKELETONS = [
    "yMMMd", "yMd", "Md", "yMMMMd", "GyMMM", "yQQQ",
    "hm", "Hm", "hms", "Hms", "yMdhm",
]

# The relative-time units and styles.
RELATIVE_UNITS = ["year", "quarter", "month", "week", "day", "hour", "minute", "second"]
RELATIVE_STYLES = ["long", "short", "narrow"]
# The relative-time offsets: the plural categories and the yesterday/tomorrow words.
RELATIVE_OFFSETS = [-2, -1, 0, 1, 2, 5, 21, 22, 100]


def build_generators():
    """Build the ICU4C C generators into a temp directory. Returns the paths."""
    import tempfile
    tmp = tempfile.mkdtemp(prefix="m4-fixtures-")
    interval_bin = os.path.join(tmp, "gen-interval-fixtures")
    relative_bin = os.path.join(tmp, "gen-relative-fixtures")
    for src, dst in [
        (os.path.join(SCRIPTS, "gen-interval-fixtures.c"), interval_bin),
        (os.path.join(SCRIPTS, "gen-relative-fixtures.c"), relative_bin),
    ]:
        cmd = [
            "cc", "-g", "-O0", "-o", dst, src,
            f"-I{ICU_INCLUDE}", f"-L{ICU_LIB}",
            "-licui18n", "-licuio", "-licuuc", "-licudata",
        ]
        result = subprocess.run(cmd, capture_output=True, text=True)
        if result.returncode != 0:
            print(f"build failed for {src}:\n{result.stderr}", file=sys.stderr)
            sys.exit(1)
    return interval_bin, relative_bin


def run_generator(bin_path, cases):
    """Run a batch generator with the given input lines; return the output lines."""
    input_text = "\n".join(cases) + "\n"
    result = subprocess.run([bin_path], input=input_text, capture_output=True, text=True)
    if result.returncode != 0:
        print(f"generator failed:\n{result.stderr}", file=sys.stderr)
        sys.exit(1)
    return [line for line in result.stdout.splitlines() if line.strip()]


def main():
    interval_bin, relative_bin = build_generators()

    # Load the existing fixtures.
    with open(FIXTURES) as f:
        data = json.load(f)

    # Generate the interval fixture cases.
    interval_cases = []
    interval_input = []
    for locale in LOCALES:
        # ICU resolves `fa` to the Persian and `th` to the Buddhist default
        # calendar; the library implements only the proleptic Gregorian calendar
        # (ROADMAP). Force ca=gregory on those locales' formatters so the
        # fixtures exercise the Gregorian calendar the library targets, matching
        # scripts/make-fixtures.py.
        gen_locale = f"{locale}-U-ca-gregory" if locale in ("fa", "th") else locale
        for tz in TIME_ZONES:
            for (from_inst, to_inst) in INTERVAL_PAIRS:
                for skel in INTERVAL_SKELETONS:
                    interval_input.append(f"{skel} {gen_locale} {tz} {from_inst} {to_inst}")
    interval_lines = run_generator(interval_bin, interval_input)
    for line in interval_lines:
        obj = json.loads(line)
        # Strip the -U-ca-gregory extension from the locale so the fixture is
        # keyed by the base locale (fa/th), matching the main fixtures.
        case_locale = obj["locale"].split("-U-")[0]
        interval_cases.append({
            "locale": case_locale,
            "timeZone": obj["timeZone"],
            "instant": int(obj["instant"]),
            "to": obj["to"],
            "kind": "interval",
            "skeleton": obj["skeleton"],
            "expected": obj["expected"],
        })

    # Generate the relative-time fixture cases.
    relative_cases = []
    relative_input = []
    for locale in LOCALES:
        for style in RELATIVE_STYLES:
            for unit in RELATIVE_UNITS:
                for offset in RELATIVE_OFFSETS:
                    # Both the numeric and the words form.
                    relative_input.append(f"{locale} {style} {unit} {offset} numeric")
                    relative_input.append(f"{locale} {style} {unit} {offset} words")
    relative_lines = run_generator(relative_bin, relative_input)
    for line in relative_lines:
        obj = json.loads(line)
        relative_cases.append({
            "locale": obj["locale"],
            "timeZone": "Etc/UTC",
            "instant": 0,
            "offset": obj["offset"],
            "unit": obj["unit"],
            "style": obj["style"],
            "numeric": obj["numeric"],
            "kind": "relative",
            "expected": obj["expected"],
        })

    # Append the new cases and record the M4 metadata.
    data["cases"].extend(interval_cases)
    data["cases"].extend(relative_cases)
    data["_meta"]["m4"] = {
        "intervalCases": len(interval_cases),
        "relativeCases": len(relative_cases),
        "note": "M4 interval and relative-time fixtures, generated by "
        "scripts/make-m4-fixtures.py via the ICU4C C generators.",
    }

    with open(FIXTURES, "w") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    print(f"make-m4-fixtures: added {len(interval_cases)} interval and "
          f"{len(relative_cases)} relative cases ({len(data['cases'])} total)")
    return 0


if __name__ == "__main__":
    sys.exit(main())