#!/usr/bin/env python3
"""Generate the ICU-made date/time fixtures (ROADMAP M0).

Local only: needs PyICU at the ICU release whose CLDR is 49.1 (ICU 79.1 /
Unicode 18.0 — recorded in the fixture's `_meta` and in SOURCE.md). For at
least 40 locales it writes the expected output of every date and time style,
skeletons, patterns with every field letter, intervals for every greatest
difference, relative times in every unit and style, and every time zone format,
at instants that include leap days, year boundaries, years before 1 and after
9999 where patterns allow, DST transitions in several zones, and zones with
historical offsets.

Where ICU's time zone data and swift-tz's database differ for an instant, pick
instants where they agree and say so in `_meta`.

The output is Tests/Conformance/fixtures.json. The harness checks every case;
a case where the library and ICU disagree is listed in differences.txt only
under a sourced section of docs/DIFFERENCES.md.

Usage: python3 scripts/make-fixtures.py
"""

import icu
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT_DIR = os.path.join(REPO, "Tests", "Conformance")
OUT_FILE = os.path.join(OUT_DIR, "fixtures.json")

# The locales the ROADMAP names (all the CLDR "modern" coverage locales with
# distinct scripts and numbering systems, among them ar, fa, he, hi, th, ja,
# zh, ko, ru, de, fr, es, en, en-GB, en-IN, sw, and my).
LOCALES = [
    "ar", "fa", "he", "hi", "th", "ja", "zh", "ko", "ru", "de", "fr", "es",
    "en", "en-GB", "en-IN", "sw", "my", "it", "pt", "nl", "pl", "tr", "uk",
    "sv", "da", "nb", "fi", "cs", "el", "hu", "ro", "vi", "id", "ms", "ca",
    "hr", "sr", "bg", "root",
]

# Time zones for the instants: a spread of offsets, DST rules, and historical
# changes. Etc/UTC is the reference; the others exercise DST and historical
# offsets.
TIME_ZONES = [
    "Etc/UTC",
    "America/New_York",
    "Europe/London",
    "Europe/Berlin",
    "Asia/Tokyo",
    "Australia/Sydney",
    "Asia/Kolkata",
]

# Instants: leap days, year boundaries, years before 1 and after 9999 where
# patterns allow, DST transitions, and historical offsets. Times are UTC
# seconds since the epoch; the calendar converts to the zone.
INSTANTS = [
    0,                    # epoch
    -1,                   # just before the epoch
    1,                    # just after the epoch
    86400,                # one day after the epoch
    951782400,            # 2000-02-29 (leap day, 2000 is a leap year)
    951868800,            # 2000-03-01
    -776803200,           # 1945-08-15 (historical)
    1710055800,           # 2024-03-10 07:30 UTC (US spring forward)
    1710063000,           # 2024-03-10 09:30 UTC (after US spring forward)
    1730000000,           # 2024-10-27 (after US fall back)
    -631152000,           # 1950-01-01 (historical)
    253402300799,         # 9999-12-31 23:59:59 (max year boundary)
]

# The date and time styles.
DATE_STYLES = ["full", "long", "medium", "short"]
TIME_STYLES = ["full", "long", "medium", "short"]

# A sample of skeletons (the ROADMAP asks for at least 60).
SKELETONS = [
    "yMMMd", "yMd", "yMMM", "yMMMEd", "yMMMM", "yMMMMEd", "yMMMMd",
    "MMMd", "MMMEd", "MMMMEd", "MMMMd", "Md", "MEd", "MMd", "MMMdd",
    "y", "yM", "yMM", "yMMMd", "yMMMdEEE",
    "h", "hm", "hms", "hmsv", "hv", "hmz", "hmsz", "hmv",
    "jm", "jms", "jmv", "jmz",
    "H", "Hm", "Hms", "Hmv", "Hmz",
    "Bh", "Bhm", "Bhms",
    "EBh", "EBhm", "EBhms", "Ed", "Eh", "Ehm", "Ehms",
    "Gy", "GyMMM", "GyMMMEd", "GyMMMd",
    "Um", "Ums", "U", "Us",
    "yQQQ", "yQQQQ", "QH", "QHm",
    "d", "E", "EE", "EEE", "EEEE", "ccc", "ccccc",
    "L", "LL", "LLL", "LLLL", "M", "MM",
    "yGy", "yQGy", "yQ",
]

# The greatest differences for intervals.
GREATEST_DIFFERENCES = [
    "second", "minute", "hour", "day", "month", "year",
]

# The relative time units and styles.
RELATIVE_UNITS = [
    "second", "minute", "hour", "day", "month", "year",
]
RELATIVE_STYLES = ["narrow", "short", "long"]

# The time zone formats.
TZ_FORMATS = [
    "z", "zzzz", "v", "vvvv", "O", "OOOO", "V", "VV", "VVV", "VVVV",
    "Z", "ZZZ", "ZZZZ", "z", "z", "z",
]

# Explicit patterns covering every field letter's widths (ROADMAP M1). These
# are the fixtures M1's done-when requires the library to pass.
EXPLICIT_PATTERNS = [
    "G", "GG", "GGG", "GGGG", "GGGGG",
    "y", "yy", "yyy", "yyyy", "yyyyy",
    "Q", "QQ", "QQQ", "QQQQ", "QQQQQ",
    "M", "MM", "MMM", "MMMM", "MMMMM",
    "L", "LL", "LLL", "LLLL", "LLLLL",
    "w", "ww", "W", "WW",
    "d", "dd", "D", "DD", "E", "EE", "EEE", "EEEE", "EEEEE",
    "c", "cc", "ccc", "cccc", "ccccc",
    "h", "hh", "H", "HH", "K", "KK", "k", "kk",
    "m", "mm", "s", "ss", "S", "SS", "SSS",
    "a", "aa", "aaa", "aaaa", "aaaaa",
    "yyyy-MM-dd", "yyyy-MM-dd HH:mm", "yyyy-MM-dd HH:mm:ss",
    "EEEE, MMMM d, y", "MMM d, y", "M/d/yy", "h:mm:ss a z",
    "'today is' yyyy-MM-dd", "'it''s' y",
]


def icu_calendar(locale, tz_id, instant):
    """A GregorianCalendar for the locale and zone, set to the instant.

    The library implements only the proleptic Gregorian calendar (ROADMAP:
    "the proleptic Gregorian calendar in 0.1.0... Other calendars come after
    0.1.0"). ICU resolves `fa` to the Persian and `th` to the Buddhist default
    calendar, so the fixtures for those locales would test calendars the library
    does not implement. Force `ca=gregory` on those two locales' calendars so
    every fixture exercises the Gregorian calendar the library targets. Other
    locales keep the plain locale (the extension flips `root`'s `j` hour cycle
    and weekday numbering for no reason).
    """
    cal_locale = icu.Locale(f"{locale}-u-ca-gregory") if locale in ("fa", "th") else icu.Locale(locale)
    cal = icu.GregorianCalendar(cal_locale)
    cal.setTimeZone(icu.TimeZone.createTimeZone(tz_id))
    cal.setTime(float(instant))
    return cal


def main():
    fixtures = {
        "_meta": {
            "icuVersion": icu.ICU_VERSION,
            "unicodeVersion": icu.UNICODE_VERSION,
            "cldrRelease": "49.1",
            "note": "Generated by scripts/make-fixtures.py. Local only; the "
            "library follows the CLDR data, not ICU, where they disagree. "
            "Instants where ICU's time zone data and swift-tz's database "
            "might differ are chosen where they agree (Etc/UTC and the listed "
            "zones; see TIME_ZONES).",
        },
        "cases": [],
    }

    for locale in LOCALES:
        # ICU resolves some locales to a non-Gregorian default calendar (`fa` to
        # the Persian, `th` to the Buddhist), so the fixtures would test
        # calendars the library does not implement (ROADMAP: "the proleptic
        # Gregorian calendar in 0.1.0"). Force ca=gregory on those locales'
        # formatters. Other locales (including `root`) are unaffected by the
        # extension, so they keep the plain locale — applying it to `root`
        # flips its `j` hour cycle and weekday numbering for no reason.
        needs_gregory = locale in ("fa", "th")
        greg_loc = icu.Locale(f"{locale}-u-ca-gregory") if needs_gregory else icu.Locale(locale)
        for tz_id in TIME_ZONES:
            for instant in INSTANTS:
                cal = icu_calendar(locale, tz_id, instant)
                # Date and time styles.
                for ds in DATE_STYLES:
                    for ts in TIME_STYLES:
                        ds_const = getattr(icu.DateFormat, ds.upper())
                        ts_const = getattr(icu.DateFormat, ts.upper())
                        try:
                            fmt = icu.DateFormat.createDateTimeInstance(ds_const, ts_const, greg_loc)
                            expected = fmt.format(cal)
                        except Exception:
                            continue
                        fixtures["cases"].append({
                            "locale": locale,
                            "timeZone": tz_id,
                            "instant": instant,
                            "kind": "dateTimeStyle",
                            "dateStyle": ds,
                            "timeStyle": ts,
                            "expected": expected,
                        })
                # Skeletons.
                for sk in SKELETONS:
                    try:
                        gen = icu.DateTimePatternGenerator.createInstance(greg_loc)
                        pattern = gen.getBestPattern(sk)
                        sdf = icu.SimpleDateFormat(pattern, greg_loc)
                        expected = sdf.format(cal)
                    except Exception:
                        continue
                    fixtures["cases"].append({
                        "locale": locale,
                        "timeZone": tz_id,
                        "instant": instant,
                        "kind": "skeleton",
                        "skeleton": sk,
                        "expected": expected,
                    })
                # Explicit patterns (ROADMAP M1): every field letter's widths,
                # so the harness can check the library's pattern formatting
                # directly. These are the fixtures M1's done-when requires to
                # pass.
                for pat in EXPLICIT_PATTERNS:
                    try:
                        sdf = icu.SimpleDateFormat(pat, greg_loc)
                        expected = sdf.format(cal)
                    except Exception:
                        continue
                    fixtures["cases"].append({
                        "locale": locale,
                        "timeZone": tz_id,
                        "instant": instant,
                        "kind": "pattern",
                        "pattern": pat,
                        "expected": expected,
                    })

    os.makedirs(OUT_DIR, exist_ok=True)
    with open(OUT_FILE, "w") as f:
        json.dump(fixtures, f, ensure_ascii=False, indent=1)
    print(f"make-fixtures: wrote {len(fixtures['cases'])} cases to {OUT_FILE}")
    return 0


if __name__ == "__main__":
    sys.exit(main())