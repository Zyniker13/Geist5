// LocaleDateData.swift — Sources/DateFormat
//
// Reads a locale's date names (months, days, eras, day periods) and week data
// (firstDay, minDays) from the generated CLDR tables (ROADMAP M2). The names
// are the locale's; the week data comes from the territory's firstDay/minDays.

/// Resolves a locale's date data and week data from the generated tables.
enum LocaleDateResolver {
  /// The month/day/era names for a locale, or the English fallback.
  static func dateData(for locale: String) -> LocaleDateData {
    // M2: read the locale's months and days from the generated tables. The
    // batch tables are keyed by locale; look up the locale (falling back to
    // the base language, then English). The 'root' locale now has vendored
    // ca-gregorian.json and timeZoneNames.json (placeholder month names and
    // the Etc/UTC "UTC" short name), so it reads from the tables like any
    // other locale.
    if let entry = localeEntry(locale) {
      return localeDateData(from: entry)
    }
    return LocaleDateData.english
  }

  /// The first day of the week (0 = Sunday … 6 = Saturday) and the minimal
  /// days in the first week for a locale, from the territory's week data.
  static func weekData(for locale: String) -> (firstDay: Int, minimalDays: Int) {
    // The 'root' locale is not a real locale; ICU treats it with US conventions
    // (firstDay=sun), not the CLDR world (001) defaults (firstDay=mon).
    if locale == "root" {
      return (0, 1)
    }
    let week = GeneratedSupplemental.weekData
    let firstDay = week["firstDay"] as? [String: String] ?? [:]
    let minDays = week["minDays"] as? [String: String] ?? [:]
    // The territory: the locale's region subtag, or the likely-subtag
    // expansion's region, or "001" (world) for a language-only locale.
    let territory = territory(for: locale)
    let fd = firstDay[territory] ?? firstDay["001"] ?? "mon"
    let md = minDays[territory] ?? minDays["001"] ?? "1"
    return (weekdayIndex(fd), Int(md) ?? 1)
  }

  /// The territory code for a locale (the region subtag, uppercased), or the
  /// likely-subtag expansion's region for a language-only locale, or "001"
  /// (the world) when neither is found.
  private static func territory(for locale: String) -> String {
    // An explicit region subtag wins.
    if let explicit = explicitRegion(locale) {
      return explicit
    }
    // A language-only locale: expand through the CLDR likely subtags.
    let likely = GeneratedSupplemental.likelySubtags
    if let expanded = likely[locale] as? String {
      if let region = regionOf(expanded) {
        return region
      }
    }
    return "001"
  }

  /// The explicit region subtag of a locale, if it has one (a 2-letter or
  /// 3-digit subtag after the language and script).
  private static func explicitRegion(_ locale: String) -> String? {
    for part in locale.split(separator: "-").dropFirst() {
      let s = String(part)
      if s.count == 2 && s.allSatisfy({ $0.isLetter }) {
        return s.uppercased()
      }
      if s.count == 3 && s.allSatisfy({ $0.isNumber }) {
        return s
      }
    }
    return nil
  }

  /// The region subtag of a locale tag (the last subtag if it is a region).
  private static func regionOf(_ locale: String) -> String? {
    for part in locale.split(separator: "-").reversed() {
      let s = String(part)
      if s.count == 2 && s.allSatisfy({ $0.isLetter }) {
        return s.uppercased()
      }
      if s.count == 3 && s.allSatisfy({ $0.isNumber }) {
        return s
      }
    }
    return nil
  }

  /// A weekday name ("sun", "mon", …) to its index (0 = Sunday).
  private static func weekdayIndex(_ name: String) -> Int {
    switch name.lowercased() {
    case "sat": return 6
    case "fri": return 5
    case "thu": return 4
    case "wed": return 3
    case "tue": return 2
    case "mon": return 1
    case "sun": return 0
    default: return 1
    }
  }

  /// Look up a locale's entry in the generated batch tables (trying the full
  /// locale, then the base language).
  private static func localeEntry(_ locale: String) -> [String: Any]? {
    // The batch tables are GeneratedDateData00…05, each a [String: Any] keyed
    // by locale. Try each batch.
    for batch in batches {
      if let entry = batch[locale] as? [String: Any] {
        return entry
      }
    }
    // Fall back to the base language.
    let base = String(locale.split(separator: "-").first ?? "")
    if base != locale {
      for batch in batches {
        if let entry = batch[base] as? [String: Any] {
          return entry
        }
      }
    }
    return nil
  }

  private static var batches: [[String: Any]] {
    [
      GeneratedDateData00.locales000000,
      GeneratedDateData01.locales000006,
      GeneratedDateData02.locales000012,
      GeneratedDateData03.locales000018,
      GeneratedDateData04.locales000024,
      GeneratedDateData05.locales000030,
      GeneratedDateData06.locales000036,
    ]
  }

  /// Build a LocaleDateData from a locale's generated entry.
  private static func localeDateData(from entry: [String: Any]) -> LocaleDateData {
    guard let gregorian = entry["gregorian"] as? [String: Any] else { return LocaleDateData.english }
    let months = gregorian["months"] as? [String: Any]
    let days = gregorian["days"] as? [String: Any]
    let formatMonthNames = monthNames(from: months, standAlone: false)
    let standAloneNames = monthNames(from: months, standAlone: true)
    let formatDayNames = dayNames(from: days)
    let standAloneDayNames = dayNames(from: days, standAlone: true)
    // M2: the quarter names (the `Q` field), format and stand-alone.
    let quarters = gregorian["quarters"] as? [String: Any]
    let formatQuarterNames = quarterNames(from: quarters, standAlone: false)
    let standAloneQuarterNames = quarterNames(from: quarters, standAlone: true)
    // M2: the day-period names (am/pm), wide and narrow.
    let dayPeriods = gregorian["dayPeriods"] as? [String: Any]
    let dayPeriodNames = dayPeriodNames(from: dayPeriods)
    // M2: the era names (AD/BC), wide, abbreviated, and narrow.
    let eras = gregorian["eras"] as? [String: Any]
    let eraNames = eraNames(from: eras)
    // M3: the time zone names (zone, metazone, gmtFormat).
    let timeZoneNames = entry["timeZoneNames"] as? [String: Any]
    // M3: the locale's territory display names, for the `v` field's country
    // fallback.
    let territories = entry["territories"] as? [String: String]
    // M2: the locale's default numbering system, for digit conversion.
    let numberingSystem = entry["defaultNumberingSystem"] as? String ?? "latn"
    // M2: the date/time style patterns, skeletons, and the atTime combining
    // patterns.
    let dateFormats = gregorian["dateFormats"] as? [String: String] ?? [:]
    let timeFormats = gregorian["timeFormats"] as? [String: String] ?? [:]
    let dateTimeFormats = gregorian["dateTimeFormats"] as? [String: Any]
    let atTime = gregorian["dateTimeFormats-atTime"] as? [String: Any]
    // M3: the date field display names ("quarter", "Quartal", …), for the
    // synthesized year/quarter skeletons.
    let dateFields = entry["dateFields"] as? [String: Any]
    return LocaleDateData(
      monthNames: formatMonthNames,
      dayNames: formatDayNames,
      standAloneMonthNames: standAloneNames,
      standAloneDayNames: standAloneDayNames,
      quarterNames: formatQuarterNames,
      standAloneQuarterNames: standAloneQuarterNames,
      dayPeriodNames: dayPeriodNames,
      dayPeriodsRaw: dayPeriods,
      eraNames: eraNames,
      timeZoneNames: timeZoneNames,
      territories: territories,
      numberingSystem: numberingSystem,
      dateFormats: dateFormats,
      timeFormats: timeFormats,
      dateTimeFormats: dateTimeFormats,
      atTime: atTime,
      dateFields: dateFields
    )
  }

  /// The quarter names (wide, abbreviated, narrow) from a locale's quarters
  /// data, indexed by quarter (1–4). The stand-alone flag selects the
  /// "stand-alone" names (the `QQQQQ` field), which differ from the "format"
  /// names (the `QQQQ` field) in some locales.
  private static func quarterNames(from quarters: [String: Any]?, standAlone: Bool) -> [PatternFormatter.Name] {
    guard let quarters = quarters else { return LocaleDateData.english.quarterNames }
    let section = standAlone
      ? (quarters["stand-alone"] as? [String: Any])
      : (quarters["format"] as? [String: Any])
    guard let section = section,
      let wide = section["wide"] as? [String: String],
      let abbreviated = section["abbreviated"] as? [String: String],
      let narrow = section["narrow"] as? [String: String]
    else {
      return standAlone ? LocaleDateData.english.standAloneQuarterNames : LocaleDateData.english.quarterNames
    }
    var names: [PatternFormatter.Name] = []
    for q in 1...4 {
      let key = String(q)
      names.append(PatternFormatter.Name(
        wide: wide[key] ?? "",
        abbreviated: abbreviated[key] ?? "",
        narrow: narrow[key] ?? ""
      ))
    }
    return names
  }

  /// The day-period names (am/pm) from a locale's dayPeriods data. The wide,
  /// abbreviated, and narrow forms of "am" and "pm".
  private static func dayPeriodNames(from dayPeriods: [String: Any]?) -> (am: PatternFormatter.Name, pm: PatternFormatter.Name) {
    guard let dayPeriods = dayPeriods,
      let format = dayPeriods["format"] as? [String: Any],
      let wide = format["wide"] as? [String: String],
      let abbreviated = format["abbreviated"] as? [String: String],
      let narrow = format["narrow"] as? [String: String]
    else {
      return LocaleDateData.english.dayPeriodNames
    }
    let am = PatternFormatter.Name(
      wide: wide["am"] ?? "AM",
      abbreviated: abbreviated["am"] ?? "AM",
      narrow: narrow["am"] ?? "a"
    )
    let pm = PatternFormatter.Name(
      wide: wide["pm"] ?? "PM",
      abbreviated: abbreviated["pm"] ?? "PM",
      narrow: narrow["pm"] ?? "p"
    )
    return (am: am, pm: pm)
  }

  /// The era names (AD/BC) from a locale's eras data. The wide (eraNames),
  /// abbreviated (eraAbbr), and narrow (eraNarrow) forms of era 0 (BC) and
  /// era 1 (AD). The root locale aliases eraNames and eraNarrow to eraAbbr, so
  /// when eraNames/eraNarrow are absent the abbreviated form stands in for all
  /// three widths.
  private static func eraNames(from eras: [String: Any]?) -> (ad: PatternFormatter.Name, bc: PatternFormatter.Name) {
    guard let eras = eras,
      let eraAbbr = eras["eraAbbr"] as? [String: String]
    else {
      return LocaleDateData.english.eraNames
    }
    let eraNames = eras["eraNames"] as? [String: String] ?? eraAbbr
    let eraNarrow = eras["eraNarrow"] as? [String: String] ?? eraAbbr
    let ad = PatternFormatter.Name(
      wide: eraNames["1"] ?? "Anno Domini",
      abbreviated: eraAbbr["1"] ?? "AD",
      narrow: eraNarrow["1"] ?? "A"
    )
    let bc = PatternFormatter.Name(
      wide: eraNames["0"] ?? "Before Christ",
      abbreviated: eraAbbr["0"] ?? "BC",
      narrow: eraNarrow["0"] ?? "B"
    )
    return (ad: ad, bc: bc)
  }

  /// The month names (wide, abbreviated, narrow) from a locale's months data.
  /// The stand-alone flag selects the "stand-alone" names (the `L` field),
  /// which differ from the "format" names (the `M` field) in some locales.
  private static func monthNames(from months: [String: Any]?, standAlone: Bool) -> [PatternFormatter.Name] {
    guard let months = months else { return LocaleDateData.english.monthNames }
    let section = standAlone
      ? (months["stand-alone"] as? [String: Any])
      : (months["format"] as? [String: Any])
    guard let section = section,
      let wide = section["wide"] as? [String: String],
      let abbreviated = section["abbreviated"] as? [String: String],
      let narrow = section["narrow"] as? [String: String]
    else {
      return standAlone ? LocaleDateData.english.standAloneMonthNames : LocaleDateData.english.monthNames
    }
    var names: [PatternFormatter.Name] = []
    for m in 1...12 {
      let key = String(m)
      names.append(PatternFormatter.Name(
        wide: wide[key] ?? "",
        abbreviated: abbreviated[key] ?? "",
        narrow: narrow[key] ?? ""
      ))
    }
    return names
  }

  /// The day names (wide, abbreviated, narrow) from a locale's days data,
  /// indexed by the absolute weekday (Sunday=0 … Saturday=6). The stand-alone
  /// flag selects the "stand-alone" names (the `c` field), which differ from
  /// the "format" names (the `E` field) in some locales.
  private static func dayNames(from days: [String: Any]?, standAlone: Bool = false) -> [PatternFormatter.Name] {
    guard let days = days else { return LocaleDateData.english.dayNames }
    let section = standAlone
      ? (days["stand-alone"] as? [String: Any])
      : (days["format"] as? [String: Any])
    guard let section = section,
      let wide = section["wide"] as? [String: String],
      let abbreviated = section["abbreviated"] as? [String: String],
      let narrow = section["narrow"] as? [String: String]
    else {
      return standAlone ? LocaleDateData.english.standAloneDayNames : LocaleDateData.english.dayNames
    }
    // The days are keyed "sun", "mon", … "sat". Index by the absolute weekday.
    let order = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"]
    var names: [PatternFormatter.Name] = []
    for key in order {
      names.append(PatternFormatter.Name(
        wide: wide[key] ?? "",
        abbreviated: abbreviated[key] ?? "",
        narrow: narrow[key] ?? ""
      ))
    }
    return names
  }
}