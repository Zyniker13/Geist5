// PatternFormatter.swift — Sources/DateFormat
//
// Formats a parsed pattern against calendar fields (ROADMAP M1). Each field
// letter's widths follow LDML Part 4: a width of 1 is the shortest form, a
// width of 2–3 the abbreviated form, 4 the wide form, 5 the narrow form. The
// month and weekday names come from the locale's CLDR data (the generated
// tables); M1 wires the numeric fields and the month/weekday names for the
// locales the data covers.

/// Formats a parsed pattern against calendar fields for a locale.
struct PatternFormatter {
  /// The locale's CLDR date data (months, days, eras, day periods), read from
  /// the generated tables. M1 uses the numeric fields and the English names
  /// as a fallback until the locale tables are wired (M2).
  let localeData: LocaleDateData
  /// The locale's tag (e.g. "en", "en-GB"), used by the `B` flexible day period
  /// to look up the locale's day-period rule set.
  let locale: String
  /// The locale's first day of the week (0 = Sunday … 6 = Saturday), used by
  /// the standalone day-of-week number forms (`c`, `cc`).
  let firstDayOfWeek: Int
  /// The time zone name (e.g. "America/New_York"), used by the time zone
  /// fields (`z`, `v`). M3.
  let timeZone: String
  /// The UTC instant (seconds since 1970), used by the time zone fields to
  /// look up the offset and DST. M3.
  let instant: Int

  /// Whether the locale prefers the 24-hour cycle, derived from its time format
  /// (a time format whose hour is "H" rather than "h ... a"). The `j` skeleton
  /// field and the `jm`/`jms`/`jmv`/`jmz` skeletons use this. The root locale
  /// synthesizes its hour cycle from English (12-hour) rather than its own
  /// 24-hour time format, so it is treated as 12-hour.
  var prefers24Hour: Bool {
    if locale == "root" { return false }
    let medium = localeData.timeFormats["medium"] ?? localeData.timeFormats["full"] ?? "h:mm:ss a"
    // A 24-hour time format uses "H" for the hour and has no "a"/"b" day period.
    return medium.contains("H") && !medium.contains("a")
  }

  /// Format `fields` with the parsed `items`, returning the formatted string.
  func format(_ fields: CalendarFields, items: [PatternItem]) -> String {
    var out = ""
    // Whether the pattern carries a minute or second field. ICU's B field
    // (UDAT_FLEXIBLE_DAY_PERIOD_FIELD) computes its day period with
    // `minute = 0; if (fHasMinute) minute = cal.get(MINUTE)` — so a pattern
    // with no minute/second field leaves minute/second at 0, and the fixed
    // noon check (hour==12 && minute==0 && second==0 && hasNoon()) passes for
    // the whole hour 12; a pattern WITH a minute/second field fails the check
    // at 12:33 and falls through to getDayPeriodForHour (afternoon). Verified
    // (PyICU 79.1): th Bh/B = "เที่ยง" (noon) but Bhm/Bhms = "ในตอนบ่าย"
    // (afternoon) at 12:33 JST.
    let patternHasMinute = items.contains { if case .field(.minute, _) = $0 { return true }; return false }
    let patternHasSecond = items.contains { if case .field(.second, _) = $0 { return true }; return false }
    for item in items {
      switch item {
      case .literal(let text):
        // Literal text (including names with ASCII digits like "Q1") is kept
        // verbatim; only the computed numeric field values are digit-localized.
        out += text
      case .field(let field, let width):
        // formatField digit-localizes its own numeric output (the localization
        // is width-dependent: Q width 1 is a number, Q width 3 is a name).
        out += formatField(field, width: width, fields: fields, patternHasMinute: patternHasMinute, patternHasSecond: patternHasSecond)
      }
    }
    return out
  }

  /// Convert the ASCII digits in `text` to the locale's numbering system's
  /// digits (M2). The "latn" system (and any system whose digits are the ASCII
  /// digits) needs no conversion. Applied only to computed numeric field values,
  /// never to literal names (which may carry ASCII digits as part of the name).
  private func localizeDigits(_ text: String) -> String {
    let system = localeData.numberingSystem
    guard system != "latn" else { return text }
    // The locale's numbering system digits, from the generated numberingSystems
    // table.
    let systems = GeneratedSupplemental.numberingSystems
    guard let systemData = systems[system] as? [String: Any],
      let digits = systemData["_digits"] as? String,
      digits.count == 10
    else {
      return text
    }
    var out = ""
    out.reserveCapacity(text.count)
    for scalar in text.unicodeScalars {
      if scalar.value >= 0x30 && scalar.value <= 0x39 {
        let index = Int(scalar.value - 0x30)
        let digitIndex = digits.index(digits.startIndex, offsetBy: index)
        out.append(digits[digitIndex])
      } else {
        out.unicodeScalars.append(scalar)
      }
    }
    return out
  }

  /// Format `fields` with a date style and a time style (M2).
  ///
  /// The date and time patterns come from the locale's dateFormats and
  /// timeFormats; they are combined with the locale's atTime format (which
  /// uses "{1} 'at' {0}" for the full and long date styles and "{1}, {0}" for
  /// the medium and short) or the date-time format.
  func formatStyle(_ fields: CalendarFields, dateStyle: String, timeStyle: String) -> String {
    let datePattern = localeData.dateFormats[dateStyle] ?? localeData.dateFormats["medium"] ?? "MMM d, y"
    let timePattern = localeData.timeFormats[timeStyle] ?? localeData.timeFormats["medium"] ?? "h:mm:ss a"
    let datePart = formatPattern(datePattern, fields: fields)
    let timePart = formatPattern(timePattern, fields: fields)
    // The combining pattern: the locale's atTime format for the date style
    // ("{1} 'at' {0}" for full/long, "{1}, {0}" for medium/short), falling
    // back to the date-time format, then "{1}, {0}".
    let atTimeStandard = (localeData.atTime?["standard"] as? [String: String])
    let combined = atTimeStandard?[dateStyle]
      ?? localeData.dateTimeFormats?[dateStyle] as? String
      ?? localeData.dateTimeFormats?["medium"] as? String
      ?? "{1}, {0}"
    return applyCombining(combined, date: datePart, time: timePart)
  }

  /// Format `fields` with a skeleton (M2).
  ///
  /// The skeleton is matched against the locale's availableFormats to find the
  /// best pattern (ICU's DateTimePatternGenerator algorithm). The match is the
  /// availableFormat whose field SET equals the skeleton's field set (ignoring
  /// widths); the matched pattern is then used with each field's width adjusted
  /// to the requested skeleton's width.
  func formatSkeleton(_ fields: CalendarFields, skeleton: String) -> String {
    let availableFormats = (localeData.dateTimeFormats?["availableFormats"] as? [String: String]) ?? [:]
    // Exact match first. ICU's adjustFieldTypes bumps the format day-of-week
    // (`E`) field's width to at least 3 even on an exact match ("E" widths 1–3
    // are equivalent), so a skeleton like the Norwegian "E" that matches the
    // "cccccc" availableFormat formats at width 3 (the abbreviated name), not
    // width 6. The stand-alone `c` field has no such bump (its widths 1–2 are
    // the numeric form).
    if let pattern = availableFormats[skeleton] {
      if (skeleton == "E" || skeleton == "EE") && pattern.first == "c" {
        // Bump the day-of-week field to width 3, keeping the pattern's letter.
        return formatPattern(String(repeating: pattern.first!, count: 3), fields: fields)
      }
      return formatPattern(pattern, fields: fields)
    }
    // Field-set match: find the availableFormat whose field CLASSES (ignoring
    // widths) equal the skeleton's field classes. Prefer the one whose widths
    // are closest. ICU treats the format and stand-alone forms of the same
    // field as equivalent (E/c day of week, M/L month, h/j hour12). Ties are
    // broken by the lexicographically smallest availableFormat key, so the
    // match is deterministic across runs (dictionary order is not).
    let skeletonFields = SkeletonSkeletonFields(skeleton, prefers24Hour: prefers24Hour)
    var bestKey: String?
    var bestPattern: String?
    var bestKeyFields: SkeletonSkeletonFields?
    var bestDistance = Int.max
    for (key, pattern) in availableFormats {
      let keyFields = SkeletonSkeletonFields(key, prefers24Hour: prefers24Hour)
      if keyFields.fieldClassSet == skeletonFields.fieldClassSet {
        // Same field classes. Compute the ICU distance (the sum of the width
        // weight differences) and prefer the closest; break ties by the
        // smallest key.
        let distance = keyFields.icuDistance(to: skeletonFields)
        if distance < bestDistance || (distance == bestDistance && key < (bestKey ?? key)) {
          bestDistance = distance
          bestKey = key
          bestPattern = pattern
          bestKeyFields = keyFields
        }
      }
    }
    if let pattern = bestPattern {
      // A full time skeleton plus the zone (`hmsz`, `hmszzzz`) whose locale
      // `timeFormats` long/full carries the same fields with a 12-hour `h` hour
      // and a zone renders as that `timeFormats` pattern, not the `hms`/`hmsv`
      // availableFormat with the zone appended: ICU registers the `timeFormats`
      // long/full as base skeletons when they carry a zone (ko `ahmsz` = "a h시
      // m분 s초 z"), and the base-skeleton match (exact `z`) wins over the
      // `hmsv` availableFormat (whose `v` needs replacing). The 24-hour locales
      // (de "HH:mm:ss z", ja, zh, …) keep the availableFormat + zone because
      // their `timeFormats` long hour is `H`, not the skeleton's `h`.
      if let timeFmt = timeFormatsBaseSkeleton(for: skeleton) {
        let formatted = formatPattern(timeFmt, fields: fields)
        if !formatted.isEmpty {
          return formatted
        }
      }
      // A stand-alone month skeleton (`L`/`LL`/`LLL`/`LLLL`) at a NAME width
      // (3–5) whose matched availableFormat carries a NUMERIC format month
      // (the bg `MMM` "MM.") must render as the stand-alone month NAME, not the
      // numeric month: ICU's getBestRaw does not match the stand-alone month to
      // the numeric-month availableFormat (its DT_DELTA field-type distance is
      // too large) and synthesizes the stand-alone month name instead. The en/
      // de/fr/ru `LLL` skeletons match the `MMM` "LLL" availableFormat (already
      // a name at the same width), so this only fires when the matched pattern's
      // month is numeric and narrower than the skeleton's name width.
      if isStandaloneMonthNameSkeleton(skeleton, matchedPattern: pattern, skeletonFields: skeletonFields),
        let name = standAloneMonthName(fields: fields, width: skeletonFields.classWidths["month"] ?? 3)
      {
        return name
      }
      // The matched availableFormat may carry a zone field of the other letter
      // (`z` generic vs `v` specific — ICU has a single ZONE field type, so a
      // `Hmz` skeleton matches the `Hmv` availableFormat). Replace the pattern's
      // zone letter with the skeleton's so the zone formats as the skeleton asked
      // (`z` → the generic name "UTC", `v` → the specific name).
      let adjusted0 = replaceZoneLetter(pattern, with: skeleton)
      // Adjust the pattern's field widths to the skeleton's widths.
      let adjusted = adjustPatternWidths(adjusted0, to: skeletonFields, matchedKeyFields: bestKeyFields)
      return formatPattern(adjusted, fields: fields)
    }
    // No availableFormat match. ICU's DateTimePatternGenerator synthesizes a
    // pattern. Two synthesized cases the fixtures exercise: a time skeleton plus
    // the zone field (`hmz`, `Hmz`, `jmz`, `hmsz`), and a year/quarter combination
    // (`Um`, `Ums`, `Us`, `QH`, `QHm`, `yQGy`).
    if let synthesized = synthesizeTimePlusZone(skeleton, availableFormats: availableFormats, fields: fields) {
      return synthesized
    }
    if let synthesized = synthesizeYearQuarter(skeleton, availableFormats: availableFormats, dateTimeFormats: localeData.dateTimeFormats, atTime: localeData.atTime, fields: fields) {
      return synthesized
    }
    // A date+time composite skeleton (e.g. `yMdhm`, `yMdHm`) with no
    // availableFormat match. ICU's DateTimePatternGenerator synthesizes these by
    // combining the date part's best pattern and the time part's best pattern with
    // the locale's dateTimeFormats combining pattern. Verified (ICU4C 79.1):
    // en getBestPattern("yMdhm") = "M/d/y, h:mm a" (the en yMd "M/d/y" + the en
    // dateTimeFormats short "{1}, {0}" + the en hm "h:mm a").
    if let synthesized = synthesizeDateTime(skeleton, availableFormats: availableFormats, fields: fields) {
      return synthesized
    }
    // Fallback: no match. Return the empty string (an expected failure).
    return ""
  }

  /// Synthesize a pattern for a date+time composite skeleton (`yMdhm`, `yMdHm`,
  /// `yMMMdHm`, …) with no availableFormat match: split the skeleton into its date
  /// fields and time fields, get each part's best pattern, and combine them with
  /// the locale's dateTimeFormats combining pattern (the short form, matching
  /// ICU's getBestPattern for date+time composites). Returns nil when the skeleton
  /// is not a date+time composite (no date field or no time field) or either part
  /// has no best pattern.
  private func synthesizeDateTime(
    _ skeleton: String,
    availableFormats: [String: String],
    fields: CalendarFields
  ) -> String? {
    // Split the skeleton into the date skeleton and the time skeleton, preserving
    // each field's width.
    var dateSkeleton = ""
    var timeSkeleton = ""
    var hasDate = false
    var hasTime = false
    var i = skeleton.startIndex
    while i < skeleton.endIndex {
      let c = skeleton[i]
      guard c.isLetter, let field = DateField(rawValue: String(c)) else {
        i = skeleton.index(after: i)
        continue
      }
      var width = 0
      var runEnd = i
      while runEnd < skeleton.endIndex && skeleton[runEnd] == c {
        width += 1
        runEnd = skeleton.index(after: runEnd)
      }
      let run = String(repeating: c, count: width)
      if PatternFormatter.isDateField(field) {
        dateSkeleton += run
        hasDate = true
      } else if PatternFormatter.isTimeField(field) {
        timeSkeleton += run
        hasTime = true
      }
      i = runEnd
    }
    guard hasDate, hasTime else { return nil }
    // The date part's best pattern and the time part's best pattern.
    let datePattern = bestPatternForSkeleton(dateSkeleton)
    let timePattern = bestPatternForSkeleton(timeSkeleton)
    guard !datePattern.isEmpty, !timePattern.isEmpty else { return nil }
    // Combine with the locale's dateTimeFormats combining pattern (the short
    // form, matching ICU's getBestPattern for date+time composites). The CLDR
    // dateTimeFormats convention: {0} is the TIME and {1} is the DATE.
    guard let dateTimeFormats = localeData.dateTimeFormats,
      let combining = dateTimeFormats["short"] as? String
    else {
      return nil
    }
    let combined = combining
      .replacingOccurrences(of: "{1}", with: datePattern)
      .replacingOccurrences(of: "{0}", with: timePattern)
    return formatPattern(combined, fields: fields)
  }

  /// Whether a field is a DATE field (era, year, quarter, month, week, day,
  /// day-of-year, day-of-week), used to split a date+time composite skeleton.
  static func isDateField(_ field: DateField) -> Bool {
    switch field {
    case .era, .year, .yearOfWeekBased, .yearSkeleton, .quarter, .month,
         .standAloneMonth, .weekOfYear, .weekOfMonth, .dayOfYear, .dayOfMonth,
         .dayOfWeek, .dayOfWeekStandalone:
      return true
    default:
      return false
    }
  }

  /// Whether a field is a TIME field (hour cycles, minute, second, fractional
  /// second, day period, zone), used to split a date+time composite skeleton.
  static func isTimeField(_ field: DateField) -> Bool {
    switch field {
    case .hour12, .hour24, .hour11, .hour24one, .hour12Skeleton, .minute,
         .second, .fractionalSecond, .dayPeriod, .dayPeriodStandAlone,
         .flexibleDayPeriod, .zoneGenericLocation, .zoneSpecific,
         .localizedGMTOffset, .localizedGMTOffsetInline, .zoneExemplarLocation,
         .iso8601Basic, .iso8601Extended:
      return true
    default:
      return false
    }
  }

  /// The best pattern string for a skeleton (the availableFormat the skeleton
  /// matches, or the skeleton's exact availableFormat), without formatting. Used
  /// by the interval formatter's `isFieldUnitIgnored` check (M4): the interval
  /// formatter needs the skeleton's best pattern to decide whether the
  /// greatest-difference field is finer than every field in the pattern.
  func bestPatternForSkeleton(_ skeleton: String) -> String {
    let availableFormats = (localeData.dateTimeFormats?["availableFormats"] as? [String: String]) ?? [:]
    if let pattern = availableFormats[skeleton] {
      return pattern
    }
    // Field-set match: the availableFormat whose field CLASSES equal the
    // skeleton's, closest widths, smallest key on ties.
    let skeletonFields = SkeletonSkeletonFields(skeleton, prefers24Hour: prefers24Hour)
    var bestKey: String?
    var bestPattern: String?
    var bestKeyFields: SkeletonSkeletonFields?
    var bestDistance = Int.max
    for (key, pattern) in availableFormats {
      let keyFields = SkeletonSkeletonFields(key, prefers24Hour: prefers24Hour)
      if keyFields.fieldClassSet == skeletonFields.fieldClassSet {
        let distance = keyFields.icuDistance(to: skeletonFields)
        if distance < bestDistance || (distance == bestDistance && key < (bestKey ?? key)) {
          bestDistance = distance
          bestKey = key
          bestPattern = pattern
          bestKeyFields = keyFields
        }
      }
    }
    return bestPattern ?? skeleton
  }

  /// The locale's `timeFormats` long/full pattern that ICU registers as a base
  /// skeleton for a full time skeleton plus the zone (`hmsz`, `hmszzzz`), or nil
  /// when the locale's `timeFormats` long/full does not carry the skeleton's
  /// fields with a 12-hour `h` hour and a zone. ICU registers the `timeFormats`
  /// long/full as base skeletons when they carry a zone (ko `ahmsz` = "a h시
  /// m분 s초 z"); the 24-hour locales (de "HH:mm:ss z") do not match the 12-hour
  /// `hmsz` skeleton, so they return nil and keep the availableFormat + zone.
  private func timeFormatsBaseSkeleton(for skeleton: String) -> String? {
    // The skeleton must be a full time skeleton plus the zone: h + m + s + z
    // (the `hmsz`/`hmszzzz` skeletons). Only the `z` (generic) letter; the `v`
    // skeletons match the `hmsv` availableFormat and are not affected.
    guard skeleton == "hmsz" || skeleton == "hmszzzz" else { return nil }
    let zoneWidth = skeleton == "hmszzzz" ? 4 : 1
    // The locale's timeFormats long (for `hmsz`) or full (for `hmszzzz`).
    let style = zoneWidth >= 4 ? "full" : "long"
    guard let pattern = localeData.timeFormats[style], !pattern.isEmpty else { return nil }
    // The timeFormats pattern must carry a 12-hour `h` hour, a minute, a second,
    // and a zone of the skeleton's width. Parse the pattern's field letters.
    var hasHour12 = false
    var hasMinute = false
    var hasSecond = false
    var zoneLetterWidth = 0
    var zoneLetter: Character?
    var i = pattern.startIndex
    var inQuote = false
    while i < pattern.endIndex {
      let c = pattern[i]
      if c == "'" {
        inQuote.toggle()
        i = pattern.index(after: i)
        continue
      }
      if inQuote {
        i = pattern.index(after: i)
        continue
      }
      if c.isLetter, let field = DateField(rawValue: String(c)) {
        var width = 0
        var runEnd = i
        while runEnd < pattern.endIndex && pattern[runEnd] == c {
          width += 1
          runEnd = pattern.index(after: runEnd)
        }
        switch field {
        case .hour12:
          hasHour12 = true
        case .minute:
          hasMinute = true
        case .second:
          hasSecond = true
        case .zoneGenericLocation, .zoneSpecific:
          zoneLetter = c
          zoneLetterWidth = width
        default:
          break
        }
        i = runEnd
      } else {
        i = pattern.index(after: i)
      }
    }
    // Require a 12-hour hour, minute, second, and a zone of the skeleton's width.
    guard hasHour12, hasMinute, hasSecond,
      let zl = zoneLetter, zl == "z", zoneLetterWidth == zoneWidth
    else { return nil }
    return pattern
  }

  /// Synthesize a pattern for a time skeleton plus the zone field (`hmz`, `Hmz`,
  /// `jmz`, `hmsz`): find the availableFormat for the skeleton's non-zone fields
  /// and append the zone field at the skeleton's zone width. Returns nil when no
  /// non-zone availableFormat matches.
  private func synthesizeTimePlusZone(
    _ skeleton: String,
    availableFormats: [String: String],
    fields: CalendarFields
  ) -> String? {
    // The skeleton's zone field width (z or v) and the non-zone skeleton.
    var zoneWidth = 0
    var nonZone = ""
    var i = skeleton.startIndex
    while i < skeleton.endIndex {
      let c = skeleton[i]
      if c == "z" || c == "v" {
        var width = 0
        var runEnd = i
        while runEnd < skeleton.endIndex && skeleton[runEnd] == c {
          width += 1
          runEnd = skeleton.index(after: runEnd)
        }
        zoneWidth = max(zoneWidth, width)
        i = runEnd
      } else {
        nonZone.append(c)
        i = skeleton.index(after: i)
      }
    }
    guard zoneWidth > 0, !nonZone.isEmpty else { return nil }
    // Match the non-zone skeleton against the availableFormats.
    let nonZoneFields = SkeletonSkeletonFields(nonZone, prefers24Hour: prefers24Hour)
    var bestPattern: String?
    var bestDistance = Int.max
    for (key, pattern) in availableFormats {
      let keyFields = SkeletonSkeletonFields(key, prefers24Hour: prefers24Hour)
      if keyFields.fieldClassSet == nonZoneFields.fieldClassSet {
        let distance = keyFields.icuDistance(to: nonZoneFields)
        if distance < bestDistance || (distance == bestDistance && key < (bestPattern ?? key)) {
          bestDistance = distance
          bestPattern = pattern
        }
      }
    }
    guard let base = bestPattern else { return nil }
    // Append the zone field at the skeleton's zone width. The zone goes after the
    // time; the locale's appendItems "Timezone" position is not used because the
    // bg/hr availableFormats already carry the zone marker ("ч.") in the time
    // pattern, so applying the appendItems format double-counts it. The zh/my
    // zone-before cases stay expected failures.
    let zoneLetter = skeleton.contains("v") ? "v" : "z"
    let adjusted = adjustPatternWidths(base, to: nonZoneFields)
    let zoneRun = String(repeating: zoneLetter, count: zoneWidth)
    return formatPattern(adjusted + " " + zoneRun, fields: fields)
  }

  /// Synthesize a pattern for a year/quarter combination skeleton (`Um`, `Ums`,
  /// `Us`, `QH`, `QHm`, `yQGy`) when no availableFormats match. ICU's
  /// DateTimePatternGenerator builds these by combining the date and time parts
  /// with the locale's dateTimeFormat. The en cases: `Um` = "1970, 0" (year,
  /// minute), `Ums` = "1970, 00:00" (year, hour-minute), `Us` = "1970, 0" (year,
  /// second), `QH` = "1, 00" (quarter, hour), `QHm` = "1, 00:00" (quarter,
  /// hour-minute), `yQGy` = "1970 AD (quarter: 1)". Returns nil when the skeleton
  /// is not one of these synthesized forms.
  private func synthesizeYearQuarter(
    _ skeleton: String,
    availableFormats: [String: String],
    dateTimeFormats: [String: Any]?,
    atTime: [String: Any]?,
    fields: CalendarFields
  ) -> String? {
    // Parse the skeleton into fields and widths.
    let parsed = SkeletonSkeletonFields(skeleton, prefers24Hour: prefers24Hour)
    let fieldClasses = parsed.classWidths

    // The year/quarter skeletons combine a date part (year, quarter, era) with a
    // time part (hour, minute, second), or are all date (yQGy).
    let hasYear = fieldClasses["y"] != nil
    let hasQuarter = fieldClasses["Q"] != nil
    let hasEra = fieldClasses["G"] != nil
    let hasHour = fieldClasses["H"] != nil || fieldClasses["hour12"] != nil
    let hasMinute = fieldClasses["m"] != nil
    let hasSecond = fieldClasses["s"] != nil
    // The date part must be PURELY year/quarter/era. A skeleton that also carries
    // a month, day, week, or day-of-year field (e.g. `yMdhm`, `yMdHm`) is a
    // date+time composite that `synthesizeDateTime` handles, not a year/quarter +
    // time skeleton. Verified (ICU4C 79.1): en getBestPattern("yMdhm") =
    // "M/d/y, h:mm a" (the full date+time), not "y, h:mm" (year + time).
    let hasOtherDateField = fieldClasses["month"] != nil || fieldClasses["d"] != nil
      || fieldClasses["dayOfWeek"] != nil || fieldClasses["w"] != nil || fieldClasses["W"] != nil
      || fieldClasses["D"] != nil || fieldClasses["L"] != nil

    // yQGy: year + era + quarter, all date fields. ICU's getBestPattern builds
    // it as the locale's "Gy" availableFormat pattern plus " ('<quarter>': Q)":
    // the en "Gy" is "y G" so yQGy is "y G ('quarter': Q)" → "1970 AD
    // (quarter: 1)"; the th "Gy" is "G y" so yQGy is "G y ('ไตรมาส': Q)"; the
    // ru "Gy" is "y 'г'. G" so yQGy is "y 'г'. G ('квартал': Q)". The literal
    // text is the locale's quarter display name, quoted so the parser treats it
    // as a literal (the word may contain a field letter); the quarter field Q
    // itself stays unquoted so it is formatted.
    if hasYear && hasEra && hasQuarter && !hasHour && !hasMinute && !hasSecond {
      let quarterWidth = fieldClasses["Q"] ?? 1
      let quarterStr = String(repeating: "Q", count: quarterWidth)
      let quarterWord = localeData.dateFields?["fields"] as? [String: Any]
      let quarterName = (quarterWord?["quarter"] as? [String: Any])?["displayName"] as? String ?? "quarter"
      // The locale's "Gy" availableFormat pattern, or the en default "y G".
      let gyPattern = availableFormats["Gy"] ?? "y G"
      let built = gyPattern + " '(" + quarterName + "': " + quarterStr + ")'"
      return formatPattern(built, fields: fields)
    }

    // Um/Ums/Us: year + time. The en pattern is "y, m" or "y, H:mm" or "y, s".
    // QH/QHm: quarter + time. The en pattern is "Q, H" or "Q, H:mm".
    if (hasYear || hasQuarter) && (hasHour || hasMinute || hasSecond) && !hasOtherDateField {
      // The date part: year or quarter. The year uses the locale's `y` availableFormat
      // (the ja "y年", zh "y年", ko "y년" carry the year suffix); the quarter is "Q".
      let datePart: String
      if hasYear {
        let yearWidth = fieldClasses["y"] ?? 1
        let yearPattern = availableFormats["y"] ?? "y"
        datePart = adjustPatternWidths(yearPattern, to: SkeletonSkeletonFields("y" + String(repeating: "y", count: yearWidth - 1), prefers24Hour: prefers24Hour))
      } else {
        let quarterWidth = fieldClasses["Q"] ?? 1
        datePart = String(repeating: "Q", count: quarterWidth)
      }
      // The time part: the locale's availableFormat for the time fields, which
      // carries the locale's widths and literals (the en "ms" is "mm:ss", the
      // fi "ms" is "m.ss", the de "H" is "HH 'Uhr'"). ICU's getBestPattern
      // appends the found availableFormat, so the time part is the locale's
      // availableFormat for the skeleton's time fields, not the skeleton's own
      // widths. Pick the availableFormat whose field classes match the
      // skeleton's time fields, preferring the closest width.
      let timePart = synthesizeTimePart(
        fieldClasses: fieldClasses,
        hasHour: hasHour,
        hasMinute: hasMinute,
        hasSecond: hasSecond,
        availableFormats: availableFormats
      )
      // Combine the date and time parts with the locale's combining pattern.
      // ICU's DateTimePatternGenerator defaults to the "atTime" combining
      // patterns for the Gregorian calendar (icu4c dtptngen.cpp: it loads
      // "DateTimePatterns%atTime" first and only falls back to the standard
      // "dateTimeFormats" when the atTime variant is missing). The atTime
      // pattern is "{1} 'klo' {0}" (fi), "{0} {1}" (vi — time before date),
      // "{1}, {0} 'ч'." (bg — the marker after the time), etc.; {1} is the
      // date and {0} the time. The fa/sw/pt/id/da atTime separators diverge
      // from ICU 79.1 (ICU renders them with an ASCII comma,
      // docs/decisions/0003), so those five locales keep the en "{1}, {0}".
      // Format the date and time parts first, then combine the formatted
      // strings (applyCombining substitutes {0}/{1} and unquotes literals;
      // passing unformatted patterns would have formatPattern re-parse them).
      let dateFormatted = formatPattern(datePart, fields: fields)
      let timeFormatted = formatPattern(timePart, fields: fields)
      let combined = combiningPattern(dateTimeFormats: dateTimeFormats, atTime: atTime)
      return applyCombining(combined, date: dateFormatted, time: timeFormatted)
    }

    return nil
  }

  /// The separator between the date and time parts of a synthesized year/quarter
  /// skeleton, from the locale's `dateTimeFormats` pattern. The CLDR pattern is
  /// "{1} {0}" (date then time), "{1}, {0}" (comma), or "{1}، {0}" (Arabic comma);
  /// {1} is the date and {0} the time. The separator is the text between the two
  /// placeholders. The en default is ", ".
  ///
  /// The fa/sw/pt/id/da `dateTimeFormats` separators diverge from ICU 79.1, which
  /// renders these locales with an ASCII comma (docs/decisions/0003); those locales
  /// keep the en comma default rather than the divergent vendored separator.
  private func combiningPattern(dateTimeFormats: [String: Any]?, atTime: [String: Any]?) -> String {
    let divergentLocales: Set<String> = ["fa", "sw", "pt", "id", "da"]
    if divergentLocales.contains(locale) {
      return "{1}, {0}"
    }
    // ICU's DateTimePatternGenerator defaults to the "atTime" combining patterns
    // for the Gregorian calendar (icu4c dtptngen.cpp: it loads
    // "DateTimePatterns%atTime" first and only falls back to the standard
    // "dateTimeFormats" when the atTime variant is missing).
    let atTimeStandard = (atTime?["standard"] as? [String: String])
    // The dateTimeFormats styles: full, long, medium, short. The synthesized
    // skeletons are short-style, so prefer "short", then "medium", then any.
    let styles = ["short", "medium", "long", "full"]
    for style in styles {
      if let pattern = atTimeStandard?[style] {
        return pattern
      }
    }
    for style in styles {
      if let pattern = dateTimeFormats?[style] as? String {
        return pattern
      }
    }
    return "{1}, {0}"
  }

  /// The time part of a synthesized year/quarter skeleton, built from the
  /// locale's availableFormats. ICU's getBestPattern appends the found
  /// availableFormat for the skeleton's time fields, so the time part carries
  /// the locale's widths and literals (the en "ms" is "mm:ss", the fi "ms" is
  /// "m.ss", the de "H" is "HH 'Uhr'"), not the skeleton's own widths. Pick
  /// the availableFormat whose field classes equal the skeleton's time fields,
  /// preferring the closest width; fall back to the skeleton's own widths when
  /// no availableFormat matches.
  private func synthesizeTimePart(
    fieldClasses: [String: Int],
    hasHour: Bool,
    hasMinute: Bool,
    hasSecond: Bool,
    availableFormats: [String: String]
  ) -> String {
    // The skeleton's time field classes (the set and the widths).
    var skeletonTimeClasses: Set<String> = []
    var skeletonTimeWidths: [String: Int] = [:]
    if hasHour {
      let cls = fieldClasses["H"] != nil ? "H" : "hour12"
      skeletonTimeClasses.insert(cls)
      skeletonTimeWidths[cls] = fieldClasses[cls] ?? 1
    }
    if hasMinute {
      skeletonTimeClasses.insert("m")
      skeletonTimeWidths["m"] = fieldClasses["m"] ?? 1
    }
    if hasSecond {
      skeletonTimeClasses.insert("s")
      skeletonTimeWidths["s"] = fieldClasses["s"] ?? 1
    }
    // Find the availableFormat whose field classes equal the skeleton's time
    // classes. Prefer the one whose widths are closest; break ties by the
    // lexicographically smallest key.
    var bestKey: String?
    var bestPattern: String?
    var bestDistance = Int.max
    for (key, pattern) in availableFormats {
      let keyFields = SkeletonSkeletonFields(key, prefers24Hour: prefers24Hour)
      // The availableFormat's field classes, ignoring any date fields (the
      // year/quarter is the date part, added separately). Only consider
      // availableFormats whose non-time fields are empty, so a weekday-carrying
      // key like "Ehm" (dayOfWeek + hour + minute) does not match a time-only
      // skeleton like QHm (hour + minute).
      let keyTimeClasses = Set(keyFields.fieldClassSet.filter { ["H", "hour12", "m", "s"].contains($0) })
      let keyNonTimeClasses = keyFields.fieldClassSet.subtracting(["H", "hour12", "m", "s"])
      if keyTimeClasses == skeletonTimeClasses && keyNonTimeClasses.isEmpty {
        // The width distance: the sum of the absolute width differences for
        // the time classes.
        var distance = 0
        for cls in skeletonTimeClasses {
          let skeletonWidth = skeletonTimeWidths[cls] ?? 1
          let patternWidth = keyFields.classWidths[cls] ?? 1
          distance += abs(skeletonWidth - patternWidth)
        }
        if distance < bestDistance || (distance == bestDistance && key < (bestKey ?? key)) {
          bestDistance = distance
          bestKey = key
          bestPattern = pattern
        }
      }
    }
    if let pattern = bestPattern {
      // ICU's adjustFieldTypes keeps the FOUND pattern's field length for the
      // hour/minute/second fields (ticket #7180: without the match-length
      // option bits, adjFieldLen = field.length()), so the availableFormat's
      // widths are what ICU renders. Use the pattern as-is.
      return pattern
    }
    // No availableFormat match: fall back to the skeleton's own widths.
    var timePart = ""
    if hasHour {
      let hourWidth = fieldClasses["H"] ?? fieldClasses["hour12"] ?? 1
      let hourLetter = fieldClasses["H"] != nil ? "H" : "h"
      timePart += String(repeating: hourLetter, count: hourWidth)
    }
    if hasMinute {
      let minuteWidth = fieldClasses["m"] ?? 1
      if !timePart.isEmpty { timePart += ":" }
      timePart += String(repeating: "m", count: minuteWidth)
    }
    if hasSecond {
      let secondWidth = fieldClasses["s"] ?? 1
      if !timePart.isEmpty { timePart += ":" }
      timePart += String(repeating: "s", count: secondWidth)
    }
    return timePart
  }

  /// Replace the pattern's zone field letter (`z` or `v`) with the skeleton's, so
  /// a matched availableFormat of one zone letter formats as the other (ICU has a
  /// single ZONE field type, so a `Hmz` skeleton matches the `Hmv` availableFormat
  /// and the pattern's `v` is replaced by the skeleton's `z`). The zone letter and
  /// its run width come from the skeleton; the pattern's zone run is replaced.
  private func replaceZoneLetter(_ pattern: String, with skeleton: String) -> String {
    // The skeleton's zone letter and width.
    var skeletonZoneLetter: Character?
    var skeletonZoneWidth = 0
    var i = skeleton.startIndex
    while i < skeleton.endIndex {
      let c = skeleton[i]
      if c == "z" || c == "v" {
        var width = 0
        var runEnd = i
        while runEnd < skeleton.endIndex && skeleton[runEnd] == c {
          width += 1
          runEnd = skeleton.index(after: runEnd)
        }
        if width > skeletonZoneWidth {
          skeletonZoneLetter = c
          skeletonZoneWidth = width
        }
        i = runEnd
      } else {
        i = skeleton.index(after: i)
      }
    }
    guard let zoneLetter = skeletonZoneLetter else { return pattern }
    // Replace the pattern's zone run (a run of `z` or `v`) with the skeleton's
    // zone letter at the skeleton's width. Quoted literals pass through.
    var out = ""
    var j = pattern.startIndex
    while j < pattern.endIndex {
      let c = pattern[j]
      if c == "'" {
        // Quoted literal: pass through verbatim.
        out.append(c)
        j = pattern.index(after: j)
        while j < pattern.endIndex {
          let q = pattern[j]
          out.append(q)
          j = pattern.index(after: j)
          if q == "'" {
            if j < pattern.endIndex && pattern[j] == "'" {
              out.append("'")
              j = pattern.index(after: j)
              continue
            }
            break
          }
        }
        continue
      }
      if c == "z" || c == "v" {
        var runEnd = pattern.index(after: j)
        while runEnd < pattern.endIndex && pattern[runEnd] == c {
          runEnd = pattern.index(after: runEnd)
        }
        // Keep the pattern's zone run width (ICU's adjustFieldTypes keeps the
        // found pattern's field length for the zone): the el `Hmz` skeleton matches
        // the `Hmv` availableFormat "HH:mm (vvvv)", and the `vvvv` stays width 4
        // (the generic long name), not the skeleton's width 1.
        let patternZoneWidth = pattern.distance(from: j, to: runEnd)
        out += String(repeating: zoneLetter, count: patternZoneWidth)
        j = runEnd
        continue
      }
      out.append(c)
      j = pattern.index(after: j)
    }
    return out
  }

  /// Adjust a pattern's field widths to match the requested skeleton's widths.
  /// For a NAME field (day of week, month, era, quarter, day period) the field
  /// takes the skeleton's width — the pattern's run is replaced outright, even
  /// when the pattern's run is wider (e.g. Norwegian "cccccc" for skeleton "EEE"
  /// becomes "ccc"). For a NUMERIC field (year, day, hour, minute, second, week)
  /// the field takes `max(skeleton width, pattern width)` — ICU widens a numeric
  /// field to the skeleton's width but never narrows it below the pattern's.
  private func adjustPatternWidths(_ pattern: String, to target: SkeletonSkeletonFields, matchedKeyFields: SkeletonSkeletonFields? = nil) -> String {
    var out = ""
    var i = pattern.startIndex
    while i < pattern.endIndex {
      let c = pattern[i]
      // Quoted literals ('…', with '' for an apostrophe) pass through verbatim:
      // the letters inside them are literal text, not fields. Without this the
      // pt "d 'de' MMM" pattern's 'de' literal has its d and e reinterpreted as
      // the day and standalone-weekday fields and the literal doubles to "dde".
      if c == "'" {
        out.append(c)
        i = pattern.index(after: i)
        while i < pattern.endIndex {
          let q = pattern[i]
          out.append(q)
          i = pattern.index(after: i)
          if q == "'" {
            // '' is an escaped apostrophe: keep scanning inside the literal.
            if i < pattern.endIndex && pattern[i] == "'" {
              out.append("'")
              i = pattern.index(after: i)
              continue
            }
            break
          }
        }
        continue
      }
      // A field letter is an uppercase or lowercase letter that is a known date
      // field. Quoted literals and other characters pass through.
      if c.isLetter, let field = DateField(rawValue: String(c)) {
        let cls = SkeletonSkeletonFields.fieldClass(field)
        // Count the run of this letter in the pattern (its current width).
        var runEnd = pattern.index(after: i)
        var patternWidth = 1
        while runEnd < pattern.endIndex && pattern[runEnd] == c {
          patternWidth += 1
          runEnd = pattern.index(after: runEnd)
        }
        if let targetWidth = target.classWidths[cls] {
          let width: Int
          // ICU's adjustFieldTypes keeps the FOUND pattern's field length when
          // the pattern field and the requested (skeleton) field disagree on
          // whether they are numeric — a numeric pattern field (month/day/year
          // width 1–2) matched by a non-numeric skeleton field (month width 3–5,
          // the name forms), or vice versa. This stops the Japanese "M月" pattern
          // (a numeric M at width 1) from being widened to the LLLL skeleton's
          // width 4 and doubling the 月 literal. The standalone day of week (`c`)
          // is exempt: ICU skips `c`/`e` in this adjustment because they have no
          // minimum field length.
          let patternIsNumeric = !SkeletonSkeletonFields.nameClasses.contains(cls) || patternWidth <= 2
          let targetIsNumeric = !SkeletonSkeletonFields.nameClasses.contains(cls) || targetWidth <= 2
          let numericMismatch = cls != "dayOfWeek" && patternIsNumeric != targetIsNumeric
          if SkeletonSkeletonFields.nameClasses.contains(cls) {
            // Name field: the skeleton's width outright. But the standalone day
            // of week (`c`) has a numeric form at widths 1–2; when the skeleton
            // asked for the FORMAT day of week (`E`, which has no numeric form),
            // keep the width at least 3 so a matched `ccc` pattern stays a name
            // rather than collapsing to the `c` numeric form.
            if cls == "dayOfWeek" && target.skeletonDayOfWeekIsFormat {
              width = max(targetWidth, 3)
            } else if numericMismatch {
              // ICU keeps the found pattern's field length on a numeric/non-
              // numeric mismatch between the pattern field and the skeleton field.
              width = patternWidth
            } else if let matched = matchedKeyFields,
                      matched.classWidths[cls] == targetWidth {
              // ICU's adjustFieldTypes keeps the FOUND pattern's field length
              // when the skeleton's field length equals the matched availableFormat
              // key's field length (skelFieldLen == reqFieldLen). This stops a
              // pattern like the Japanese "M月" (month + the literal 月, whose
              // month name already ends in 月) from being widened to "MMM月" and
              // doubling the 月.
              width = patternWidth
            } else {
              width = targetWidth
            }
          } else {
            // Numeric field. ICU's adjustFieldTypes sets adjFieldLen to the
            // REQUESTED skeleton's width (reqFieldLen) unless the pattern field
            // and the skeleton field disagree on numeric-ness, or the matched
            // availableFormat key's field length equals the skeleton's
            // (skelFieldLen == reqFieldLen — an exact or same-width match), in
            // which case the FOUND pattern's width wins. The library's earlier
            // max(skeleton, pattern) was wrong: the ru "dd.MM" Md pattern
            // matched by the MMd skeleton (month 2, day 1) must render day at
            // the skeleton's width 1 ("1.01"), not the pattern's width 2.
            if numericMismatch {
              width = patternWidth
            } else if let matched = matchedKeyFields,
                      matched.classWidths[cls] == targetWidth {
              width = patternWidth
            } else {
              width = targetWidth
            }
          }
          out += String(repeating: c, count: width)
        } else {
          out += String(repeating: c, count: patternWidth)
        }
        i = runEnd
      } else {
        out.append(c)
        i = pattern.index(after: i)
      }
    }
    return out
  }

  /// Format `fields` with a pattern string.
  func formatPattern(_ pattern: String, fields: CalendarFields) -> String {
    guard let items = try? PatternParser.parse(pattern) else { return "" }
    return format(fields, items: items)
  }

  /// Apply a combining pattern like "{1}, {0}" (time, separator, date) to the
  /// date and time parts. {0} is the date, {1} is the time. Quoted literals
  /// ('…', with '' for an apostrophe) are unquoted; other text passes through.
  private func applyCombining(_ combined: String, date: String, time: String) -> String {
    var out = ""
    var i = combined.startIndex
    while i < combined.endIndex {
      let c = combined[i]
      if c == "{" {
        if let close = combined[combined.index(after: i)...].firstIndex(of: "}") {
          let inner = String(combined[combined.index(after: i)..<close])
          // The CLDR dateTimeFormats/atTime convention: {0} is the TIME and {1} is
          // the DATE (e.g. en "{1} at {0}" → "date at time").
          if inner == "0" {
            out += time
          } else if inner == "1" {
            out += date
          } else {
            out += inner
          }
          i = combined.index(after: close)
        } else {
          out.append(c)
          i = combined.index(after: i)
        }
      } else if c == "'" {
        // A quoted literal: consume until the closing quote, collapsing '' to
        // a single apostrophe.
        var j = combined.index(after: i)
        var literal = ""
        while j < combined.endIndex {
          if combined[j] == "'" {
            let next = combined.index(after: j)
            if next < combined.endIndex && combined[next] == "'" {
              literal += "'"
              j = combined.index(after: next)
            } else {
              j = next
              break
            }
          } else {
            literal.append(combined[j])
            j = combined.index(after: j)
          }
        }
        out += literal
        i = j
      } else {
        out.append(c)
        i = combined.index(after: i)
      }
    }
    return out
  }

  /// Format one field with its width. The numeric fields digit-localize their
  /// output to the locale's numbering system; the name fields (era, month/
  /// weekday/quarter/day-period names) keep their ASCII digits, which are part
  /// of the name.
  private func formatField(_ field: DateField, width: Int, fields: CalendarFields, patternHasMinute: Bool = false, patternHasSecond: Bool = false) -> String {
    switch field {
    case .era:
      // G: the era name. Width 1–3: abbreviated; 4: wide; 5: narrow. The
      // locale's era names from the CLDR data.
      return formatEra(fields.era, width: width)
    case .year, .yearSkeleton:
      // y/U: the year. Width 1: at least 2 digits (no padding beyond); 2: the
      // abbreviated year (last 2 digits); 3–4: the full year padded to 4;
      // 5+: the cyclic year (handled by the formatter's cyclic flag, M2).
      return localizeDigits(formatYear(fields.year, width: width))
    case .yearOfWeekBased:
      return localizeDigits(formatYear(fields.year, width: width))
    case .quarter:
      // Q: the quarter. Width 1–2: the number (padded, localized); 3: the
      // abbreviated name ("Q1", not localized); 4: the wide name; 5: the narrow.
      if width <= 2 {
        return localizeDigits(formatQuarter(fields.quarter, width: width, standAlone: false))
      }
      return formatQuarter(fields.quarter, width: width, standAlone: false)
    case .month:
      // M: the month. Width 1–2: the number (localized); 3–5: the name.
      if width <= 2 {
        return localizeDigits(formatMonth(fields.month, width: width, standAlone: false))
      }
      return formatMonth(fields.month, width: width, standAlone: false)
    case .standAloneMonth:
      if width <= 2 {
        return localizeDigits(formatMonth(fields.month, width: width, standAlone: true))
      }
      return formatMonth(fields.month, width: width, standAlone: true)
    case .weekOfYear:
      return localizeDigits(pad(fields.weekOfYear, width: max(width, 1), min: 1))
    case .weekOfMonth:
      return localizeDigits(pad(fields.weekOfMonth, width: max(width, 1), min: 1))
    case .dayOfYear:
      return localizeDigits(pad(fields.dayOfYear, width: max(width, 1), min: 1))
    case .dayOfMonth:
      return localizeDigits(pad(fields.day, width: max(width, 1), min: 1))
    case .dayOfWeek, .dayOfWeekStandalone:
      // E/c: width 1–2 (c only) is the number; 3–5 is the name.
      let formatted = formatWeekday(fields, width: width, absolute: fields.dayOfWeekAbsolute, firstDayOfWeek: firstDayOfWeek, standalone: field == .dayOfWeekStandalone)
      if field == .dayOfWeekStandalone && width <= 2 {
        return localizeDigits(formatted)
      }
      return formatted
    case .hour12:
      // h: 1–12. Width 1: at least 1 digit; width 2+: padded to 2.
      let h = fields.hour % 12 == 0 ? 12 : fields.hour % 12
      return localizeDigits(pad(h, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .hour12Skeleton:
      // j: the hour in the locale's preferred cycle. A 24-hour-preference locale
      // (its time format uses "H") formats "j" as the 24-hour hour; a 12-hour
      // locale formats it as the 12-hour hour with the day period.
      if prefers24Hour {
        return localizeDigits(pad(fields.hour, width: max(width, 1), min: width >= 2 ? 2 : 1))
      }
      let h = fields.hour % 12 == 0 ? 12 : fields.hour % 12
      return localizeDigits(pad(h, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .hour24:
      // H: 0–23. Width 1: at least 1 digit; width 2+: padded to 2.
      return localizeDigits(pad(fields.hour, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .hour11:
      // K: 0–11. Width 1: at least 1 digit; width 2+: padded to 2.
      return localizeDigits(pad(fields.hour % 12, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .hour24one:
      // k: 1–24. Width 1: at least 1 digit; width 2+: padded to 2.
      let k = fields.hour == 0 ? 24 : fields.hour
      return localizeDigits(pad(k, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .minute:
      // m: 0–59. Width 1: at least 1 digit; width 2+: padded to 2.
      return localizeDigits(pad(fields.minute, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .second:
      // s: 0–59. Width 1: at least 1 digit; width 2+: padded to 2.
      return localizeDigits(pad(fields.second, width: max(width, 1), min: width >= 2 ? 2 : 1))
    case .fractionalSecond:
      // S: fractional seconds. Width is the number of digits.
      let frac = String(fields.nanosecond).padding(toLength: 9, withPad: "0", startingAt: 0)
      return localizeDigits(String(frac.prefix(max(width, 1))))
    case .dayPeriod, .dayPeriodStandAlone:
      // a / b: am/pm. Width 1–4: the wide/abbreviated form ("AM"/"PM"); 5:
      // the narrow form ("a"/"p"). The locale's day-period names.
      return formatDayPeriod(fields.dayPeriod, width: width)
    case .flexibleDayPeriod:
      // B: the flexible day period (midnight, in the morning, noon, in the
      // afternoon, in the evening, at night, …). The locale's day-period rule
      // set gives the hour ranges; the name comes from the locale's day-period
      // names at the wide width. The fixed noon/midnight check depends on
      // whether the pattern carries a minute/second field (ICU leaves minute/
      // second at 0 when the pattern has none, so the fixed noon check passes
      // for the whole hour 12 on a minute-less pattern).
      return formatFlexibleDayPeriod(hour: fields.hour, width: width, patternHasMinute: patternHasMinute, patternHasSecond: patternHasSecond)
    case .zoneGenericLocation:
      // z: the generic time zone name (M3). Width 1–3 is the generic short,
      // width 4+ the generic long. The metazone/zone name for the instant's DST
      // type, or the localized GMT (short for width 1–3, long for width 4+).
      return formatGenericZone(width: width)
    case .zoneSpecific:
      // v: the specific/exemplar time zone name (M3). Width 1 is the generic
      // short non-location format; width 4 is the generic long. The metazone
      // short/long generic, the country/exemplar with the region format, or the
      // localized GMT.
      return formatSpecificZone(width: width)
    case .localizedGMTOffset, .localizedGMTOffsetInline, .zoneExemplarLocation,
         .iso8601Basic, .iso8601Extended:
      // Other time zone formats land in later milestones; emit a placeholder.
      return ""
    }
  }

  /// The generic time zone name (`z`): the metazone short name for the
  /// instant's DST type, the zone's own name, or the localized GMT. Width 1–3 is
  /// the generic short (the metazone/zone short name); width 4+ is the generic
  /// long (the metazone/zone long standard/daylight name).
  private func formatGenericZone(width: Int) -> String {
    let tzNames = localeData.timeZoneNames
    let metazoneTable = tzNames?["metazone"] as? [String: Any]
    let useLong = width >= 4
    let isDST = TimeZones.isDST(zone: timeZone, at: instant)
    let key = isDST ? "daylight" : "standard"
    // The zone's metazone at the instant (from the metaZones data).
    if let metazoneName = TimeZones.metazone(for: timeZone, at: instant),
      let metazone = metazoneTable?[metazoneName] as? [String: Any]
    {
      let section = useLong ? (metazone["long"] as? [String: Any]) : (metazone["short"] as? [String: Any])
      // ICU's z field uses the metazone standard/daylight name for the instant's DST
      // type and falls back to the localized GMT when the name is absent — it does
      // NOT use the metazone generic name (the generic is the `v` field's name). The
      // British/Irish metazones have no standard (the CLDR XML gives only generic and
      // daylight), so Europe/London and Europe/Dublin render with the localized GMT.
      if let name = section?[key] as? String {
        return name
      }
    }
    // The zone's own name (like Etc/UTC): short for width 1–3, long for width 4+.
    if let zoneEntry = lookupZone(tzNames) {
      let section = useLong ? (zoneEntry["long"] as? [String: Any]) : (zoneEntry["short"] as? [String: Any])
      if let name = section?["standard"] as? String {
        return name
      }
    }
    // Fall back to the localized GMT. Width 1–3 is the short localized GMT
    // ("GMT-5"), width 4+ the long localized GMT ("GMT-05:00").
    return localizedGMT(long: useLong)
  }

  /// The specific/exemplar time zone name (`v`): ICU's generic non-location format. Per
  /// `tzgnames.cpp` `formatGenericNonLocationName`, when the zone's metazone is known at the
  /// instant, ICU uses the metazone STANDARD name when the zone uses standard time around the
  /// instant (`useStandard`: no DST transition within 184 days), else the metazone GENERIC name,
  /// rejecting a standard that equals the generic; it falls back to the generic location name
  /// (the country with the region format, else the exemplar city) and then the localized GMT.
  /// Width 1 uses the short forms, width 4 the long forms.
  private func formatSpecificZone(width: Int) -> String {
    let tzNames = localeData.timeZoneNames
    let metazoneTable = tzNames?["metazone"] as? [String: Any]
    let useLong = width >= 4
    let isDST = TimeZones.isDST(zone: timeZone, at: instant)
    if let metazoneName = TimeZones.metazone(for: timeZone, at: instant),
      let metazone = metazoneTable?[metazoneName] as? [String: Any]
    {
      let section = useLong ? (metazone["long"] as? [String: Any]) : (metazone["short"] as? [String: Any])
      let generic = section?["generic"] as? String
      // ICU's useStandard: the zone uses standard time around the instant when no DST
      // transition falls within 184 days. Then the standard name is used (unless it equals
      // the generic, a CLDR data quirk ICU rejects); otherwise the generic name is used.
      if TimeZones.usesStandardTime(zone: timeZone, at: instant) {
        let standard = section?[isDST ? "daylight" : "standard"] as? String
        if let standard, standard != generic {
          return standard
        }
      }
      if let generic {
        return generic
      }
    }
    // No metazone (or no name in it): ICU falls back to the generic location name — the
    // country name with the region format when the zone is the country's primary zone, else
    // the exemplar city with the region format (M3).
    if let name = genericLocationName() {
      return name
    }
    // Fall back to the localized GMT.
    return localizedGMT(long: useLong)
  }

  /// The generic location name for the `v` field when the metazone has no short
  /// name: the country name with the locale's region format when the zone is its
  /// country's primary zone, else the exemplar city with the region format. Returns
  /// nil when the zone has no country (the caller falls back to the localized GMT).
  private func genericLocationName() -> String? {
    let zoneCountries = GeneratedSupplemental.zoneCountries
    guard let zoneTable = zoneCountries["zone"] as? [String: String],
      let country = zoneTable[timeZone]
    else {
      return nil
    }
    let primaryZones = zoneCountries["primaryZones"] as? [String: String] ?? [:]
    let singleZoneCountries = Set(zoneCountries["singleZoneCountries"] as? [String] ?? [])
    // isPrimary: the country has a single canonical zone, or the zone is the
    // country's designated primary zone.
    let isPrimary = singleZoneCountries.contains(country) || primaryZones[country] == timeZone
    // The location: the country name when primary, else the exemplar city.
    // ICU's regionDisplayName returns the country CODE when the locale has no
    // territory names (the root locale), so the root `v` field for
    // Europe/London is "GB", not the localized GMT (icu4c tzgnames.cpp
    // TZGNCore::getGenericLocationName: fLocaleDisplayNames->regionDisplayName).
    let location: String
    if isPrimary {
      location = localeData.territories?[country] ?? country
    } else {
      location = exemplarCity()
    }
    let regionFormat = (localeData.timeZoneNames?["regionFormat"] as? String) ?? "{0} Time"
    return regionFormat.replacingOccurrences(of: "{0}", with: location)
  }

  /// The exemplar city for the zone: the locale's `exemplarCity` for the zone when
  /// present, else the city part of the zone ID (the segment after the slash, with
  /// underscores replaced by spaces).
  private func exemplarCity() -> String {
    if let zoneEntry = lookupZone(localeData.timeZoneNames),
      let city = zoneEntry["exemplarCity"] as? String, !city.isEmpty
    {
      return city
    }
    // The city part of the zone ID (e.g. "Australia/Sydney" → "Sydney").
    if let slash = timeZone.lastIndex(of: "/") {
      return String(timeZone[timeZone.index(after: slash)...]).replacingOccurrences(of: "_", with: " ")
    }
    return timeZone.replacingOccurrences(of: "_", with: " ")
  }

  /// Look up the zone's entry in the locale's timeZoneNames zone table. The
  /// zone table is nested by continent (e.g. zone.America["New_York"]).
  private func lookupZone(_ tzNames: [String: Any]?) -> [String: Any]? {
    guard let zone = tzNames?["zone"] as? [String: Any] else { return nil }
    let parts = timeZone.split(separator: "/")
    guard parts.count == 2 else { return zone[String(timeZone)] as? [String: Any] }
    let continent = String(parts[0])
    let city = String(parts[1])
    if let continentEntry = zone[continent] as? [String: Any] {
      return continentEntry[city] as? [String: Any]
    }
    return nil
  }

  /// The localized GMT offset (the `gmtFormat` with the instant's offset),
  /// e.g. "GMT-5", "GMT+5:30", "GMT+0". The `long` flag selects the long
  /// localized GMT (width 4+, "GMT-05:00": zero-padded hours and minutes always
  /// shown) over the short one (width 1–3, "GMT-5": hours not padded, minutes
  /// omitted when zero).
  private func localizedGMT(long: Bool = false) -> String {
    let tzNames = localeData.timeZoneNames
    let gmtFormat = (tzNames?["gmtFormat"] as? String) ?? "GMT{0}"
    let offset = TimeZones.offset(zone: timeZone, at: instant)
    let offsetString = formatGMTOffset(offset, long: long)
    // The GMT offset digits are localized to the locale's numbering system.
    return localizeDigits(gmtFormat.replacingOccurrences(of: "{0}", with: offsetString))
  }

  /// Format a UTC offset in seconds as the localized GMT offset suffix: the
  /// sign, the hours, and (when non-zero) the minutes. E.g. -5 hours -> "-5",
  /// +5:30 -> "+5:30", 0 -> "+0". The negative sign and the hour/minute separator
  /// come from the locale's hourFormat (e.g. Danish "+HH.mm;-HH.mm" uses "." and
  /// the Unicode-minus locales use "−"), so they match ICU. The `long` flag
  /// (width 4+) zero-pads the hours and always shows the minutes ("GMT-05:00");
  /// the short form (width 1–3) leaves the hours unpadded and omits zero minutes
  /// ("GMT-5").
  private func formatGMTOffset(_ offsetSeconds: Int, long: Bool = false) -> String {
    // The locale's hourFormat is "+HH:mm;−HH:mm" (positive;negative). Each half is
    // parsed like ICU's TimeZoneFormat::parseOffsetPattern into a sequence of text
    // and time fields: "H" is the hour, "m" the minute, "s" the second, and every
    // other character (the sign, the ":", the direction marks U+200E/U+200F that
    // Hebrew and Arabic hourFormats carry) is literal text kept in the output. The
    // long form (width 4+) always shows the minutes; the short form (width 1–3)
    // omits a zero minute and a zero second.
    let hourFormat = (localeData.timeZoneNames?["hourFormat"] as? String) ?? "+HH:mm;-HH:mm"
    let halves = hourFormat.split(separator: ";", maxSplits: 1).map(String.init)
    let positiveHalf = halves[0]
    let negativeHalf = halves.count > 1 ? halves[1] : "-HH:mm"
    let half: Substring = offsetSeconds < 0 ? negativeHalf[...] : positiveHalf[...]
    let absOffset = abs(offsetSeconds)
    let hours = absOffset / 3600
    let minutes = (absOffset % 3600) / 60
    let seconds = absOffset % 60
    // Parse the half into text runs and time fields, mirroring parseOffsetPattern.
    // The short form (width 1–3) shows the hour, and the minutes only when they
    // are non-zero (ICU uses the hour-only pattern for a zero minute and the
    // hour:minute pattern otherwise). A trailing direction mark such as the
    // Hebrew/Arabic hourFormat's trailing U+200E is kept only in the long form
    // (width 4+), which shows the whole pattern.
    var result = ""
    var pendingText = ""
    var i = half.startIndex
    while i < half.endIndex {
      let ch = half[i]
      switch ch {
      case "H":
        var j = i
        while j < half.endIndex && half[j] == "H" { j = half.index(after: j) }
        result += pendingText
        pendingText = ""
        result += long ? String(format: "%02d", hours) : "\(hours)"
        i = j
      case "m":
        var j = i
        while j < half.endIndex && half[j] == "m" { j = half.index(after: j) }
        // The short form shows the minutes only when non-zero; the long form
        // always shows them. When the minute is omitted, the pending text before
        // it (the ":") is dropped too, so "GMT-5" not "GMT-5:".
        if long || minutes != 0 {
          result += pendingText
          pendingText = ""
          result += String(format: "%02d", minutes)
        } else {
          pendingText = ""
        }
        i = j
      case "s":
        var j = i
        while j < half.endIndex && half[j] == "s" { j = half.index(after: j) }
        if long || seconds != 0 {
          result += pendingText
          pendingText = ""
          result += String(format: "%02d", seconds)
        } else {
          pendingText = ""
        }
        i = j
      default:
        pendingText.append(ch)
        i = half.index(after: i)
      }
    }
    // The long form keeps a trailing text run (the he/ar hourFormat's trailing
    // U+200E); the short form drops it (ICU truncates at the hour field).
    if long {
      result += pendingText
    }
    return result
  }

  /// Format a year with its width.
  private func formatYear(_ year: Int, width: Int) -> String {
    switch width {
    case 1:
      // At least 2 digits, no padding beyond the year's own digits.
      return String(year)
    case 2:
      // The abbreviated year: the last 2 digits.
      return String(format: "%02d", year % 100)
    default:
      // 3–4+: the full year, padded to at least 4 digits.
      return pad(year, width: max(width, 4), min: 4)
    }
  }

  /// Decompose a skeleton or pattern into its fields and widths, for the
  /// skeleton matcher's field-set comparison and width adjustment.
  struct SkeletonSkeletonFields {
    /// The set of field letters present (order-independent).
    let fieldSet: Set<DateField>
    /// The width of each field letter.
    let widths: [DateField: Int]
    /// Whether the locale prefers the 24-hour cycle (its time format uses "H").
    /// The `j` skeleton field maps to the hour24 class for such a locale.
    var prefers24Hour: Bool = false
    /// Whether the skeleton's day-of-week field is the FORMAT form (`E`), which
    /// has no numeric form, rather than the stand-alone form (`c`), whose widths
    /// 1–2 are the number. Used to keep a matched `ccc` pattern a name for an `E`
    /// skeleton.
    var skeletonDayOfWeekIsFormat: Bool = false

    init(_ skeleton: String, prefers24Hour: Bool = false) {
      self.prefers24Hour = prefers24Hour
      var fields = Set<DateField>()
      var widths: [DateField: Int] = [:]
      var i = skeleton.startIndex
      while i < skeleton.endIndex {
        let c = skeleton[i]
        if c.isLetter, let field = DateField(rawValue: String(c)) {
          // Count the run of this letter.
          var width = 0
          var runEnd = i
          while runEnd < skeleton.endIndex && skeleton[runEnd] == c {
            width += 1
            runEnd = skeleton.index(after: runEnd)
          }
          fields.insert(field)
          widths[field] = width
          i = runEnd
        } else {
          i = skeleton.index(after: i)
        }
      }
      self.fieldSet = fields
      self.widths = widths
      // The skeleton's day-of-week field is the FORMAT form (`E`) when it contains
      // `E` (not `c`).
      self.skeletonDayOfWeekIsFormat = fields.contains(.dayOfWeek)
    }

    /// The field class a field belongs to for skeleton matching. ICU's
    /// DateTimePatternGenerator treats the format and stand-alone forms of the
    /// same field as equivalent: `E`/`c` (day of week) and `M`/`L` (month) match
    /// each other. All other fields match only themselves.
    static func fieldClass(_ field: DateField) -> String {
      switch field {
      case .dayOfWeek, .dayOfWeekStandalone:
        return "dayOfWeek"
      case .month, .standAloneMonth:
        return "month"
      case .hour12, .hour12Skeleton:
        return "hour12"
      case .year, .yearSkeleton:
        return "y"
      case .zoneGenericLocation, .zoneSpecific:
        // ICU has a single ZONE field type: both `z` (generic location) and `v`
        // (specific) map to it, so a `Hmz` skeleton matches the `Hmv` availableFormat
        // ("HH:mm v", hour width 2) rather than the `Hm` one ("H:mm", hour width 1).
        return "zone"
      default:
        return field.rawValue
      }
    }

    /// The field class for the skeleton matcher, given the locale's hour
    /// preference. The `j` skeleton field is the hour in the locale's preferred
    /// cycle: a 24-hour locale matches the `H` (hour24) availableFormats, a
    /// 12-hour locale matches the `h` (hour12) ones.
    static func fieldClass(_ field: DateField, prefers24Hour: Bool) -> String {
      if field == .hour12Skeleton {
        return prefers24Hour ? "H" : "hour12"
      }
      return fieldClass(field)
    }

    /// The field classes whose output is a NAME (day of week, month, era, day
    /// period). A name field takes the skeleton's width outright in the width
    /// adjustment; the other (numeric and quarter) classes take the max of the
    /// skeleton and pattern widths. The quarter is a name class at widths 3–5
    /// (the abbreviated/wide/narrow names) and numeric at widths 1–2, like the
    /// month: the skeleton "yQ" (Q width 1) matches "yQQQ" (Q width 3) and ICU
    /// keeps the pattern's width 3 (the name), while a numeric skeleton Q stays
    /// numeric. The nameClasses membership drives the numeric/non-numeric
    /// mismatch check below; the width 1–2 vs 3–5 split is by `patternWidth`.
    static let nameClasses: Set<String> = ["dayOfWeek", "month", "Q", "G", "a", "b", "B"]

    /// The set of field CLASSES present (order-independent), for the
    /// field-set comparison. The `j` skeleton field maps to the hour24 class for
    /// a 24-hour-preference locale and the hour12 class otherwise.
    var fieldClassSet: Set<String> {
      Set(fieldSet.map { SkeletonSkeletonFields.fieldClass($0, prefers24Hour: prefers24Hour) })
    }

    /// The width of each field CLASS (the maximum width among the fields in
    /// the class), for the width adjustment.
    var classWidths: [String: Int] {
      var result: [String: Int] = [:]
      for (field, width) in widths {
        let cls = SkeletonSkeletonFields.fieldClass(field, prefers24Hour: prefers24Hour)
        if let existing = result[cls] {
          result[cls] = max(existing, width)
        } else {
          result[cls] = width
        }
      }
      return result
    }

    /// The sum of the absolute width differences for the field classes in
    /// common.
    func widthDistance(to other: SkeletonSkeletonFields) -> Int {
      var distance = 0
      for (cls, width) in classWidths {
        if let otherWidth = other.classWidths[cls] {
          distance += abs(width - otherWidth)
        }
      }
      return distance
    }

    /// ICU's DateTimePatternGenerator distance: each field's width is encoded
    /// as a weight, and the distance is the sum of the absolute weight
    /// differences. A numeric-width field (e.g. month width 1–2) encodes as
    /// `base + width`, so two numeric widths are close (difference = the width
    /// difference); a name-width field (e.g. month width 3 = abbreviated)
    /// encodes as a large negative weight, far from any numeric width. This is
    /// why the skeleton "MMd" (month width 2, numeric) matches the availableFormat
    /// "Md" (month width 1, numeric) rather than "MMMd" (month width 3,
    /// abbreviated): the numeric month is far closer to another numeric month
    /// than to an abbreviated one.
    func icuDistance(to other: SkeletonSkeletonFields) -> Int {
      var distance = 0
      for (cls, width) in classWidths {
        if let otherWidth = other.classWidths[cls] {
          distance += abs(SkeletonSkeletonFields.icuWeight(field: cls, width: width)
            - SkeletonSkeletonFields.icuWeight(field: cls, width: otherWidth))
        }
      }
      return distance
    }

    /// ICU's weight for a field class at a width. The numeric-width classes
    /// (year, month, day, quarter, hour, minute, second, week, day-of-year)
    /// encode as a positive base plus the width, so widths within the numeric
    /// range are close; the name-width classes (day of week, era, day period)
    /// and the abbreviated/wide/narrow month and quarter widths encode as large
    /// negative weights, far from the numeric range. Mirrors ICU's
    /// DateTimePatternGenerator `types` table weights (NUMERIC = 0x100, SHORT =
    /// -0x103, LONG = -0x104, NARROW = -0x101).
    static func icuWeight(field cls: String, width: Int) -> Int {
      // The numeric-base fields: their width 1–2 (or 1–3) is the numeric form.
      // The `cls` is the field CLASS from fieldClass: "month" (M/L), "d" (day),
      // "y" (year/y/U), "hour12" (h/j), and the raw letters for the rest.
      let numericBase: Int?
      switch cls {
      case "y": numericBase = 0x100 // YEAR NUMERIC
      case "month": numericBase = 0x100 // MONTH NUMERIC (width 1–2)
      case "d": numericBase = 0x100 // DAY NUMERIC (width 1–2)
      case "Q": numericBase = 0x100 // QUARTER NUMERIC (width 1–2)
      case "w": numericBase = 0x100 // WEEK_OF_YEAR NUMERIC
      case "W": numericBase = 0x100 // WEEK_OF_MONTH NUMERIC
      case "D": numericBase = 0x100 // DAY_OF_YEAR NUMERIC
      case "m": numericBase = 0x100 // MINUTE NUMERIC
      case "s": numericBase = 0x100 // SECOND NUMERIC
      case "H", "h", "K", "k", "hour12": numericBase = 0x100 // HOUR NUMERIC
      default: numericBase = nil
      }
      if let base = numericBase {
        // The numeric widths: 1–2 are numeric (base + width); 3+ are the name
        // widths (SHORT/LONG/NARROW), which are far from the numeric range.
        if width <= 2 {
          return base + width
        }
        return nameWeight(width)
      }
      // The name fields (day of week, era, day period) and the month/quarter
      // name widths: the weight is the name weight (negative, far from numeric).
      return nameWeight(width)
    }

    /// The weight for a name width: 3 = SHORT (-0x103), 4 = LONG (-0x104),
    /// 5 = NARROW (-0x101), 6+ = SHORTER (-0x102). Widths 1–2 in a name field
    /// (the day-of-week `E` abbreviated range) also map to SHORT.
    static func nameWeight(_ width: Int) -> Int {
      switch width {
      case 1, 2, 3: return -0x103 // SHORT
      case 4: return -0x104 // LONG
      case 5: return -0x101 // NARROW
      default: return -0x102 // SHORTER
      }
    }
  }

  /// Format a month with its width. The stand-alone flag selects the
  /// stand-alone names (the `L` field), which differ from the format names
  /// (the `M` field) in some locales.
  private func formatMonth(_ month: Int, width: Int, standAlone: Bool) -> String {
    let names = standAlone ? localeData.standAloneMonthNames : localeData.monthNames
    switch width {
    case 1:
      return String(month)
    case 2:
      return String(format: "%02d", month)
    case 3:
      return names.count >= month ? names[month - 1].abbreviated : String(month)
    case 4:
      return names.count >= month ? names[month - 1].wide : String(month)
    case 5:
      return names.count >= month ? names[month - 1].narrow : String(month)
    default:
      return String(month)
    }
  }

  /// Whether `skeleton` is a pure stand-alone month skeleton (`L` repeated) at a
  /// NAME width (3–5) whose matched availableFormat pattern carries a NUMERIC
  /// format month narrower than the skeleton's name width — the case where ICU
  /// synthesizes the stand-alone month name instead of matching the numeric-month
  /// availableFormat (the bg `LLL` → `MMM` "MM." case). Returns false for the
  /// en/de/fr/ru `LLL` skeletons, whose `MMM` "LLL" pattern is already a name at
  /// the same width.
  private func isStandaloneMonthNameSkeleton(_ skeleton: String, matchedPattern: String, skeletonFields: SkeletonSkeletonFields) -> Bool {
    // The skeleton must be purely `L` (one or more), at a name width (3–5).
    guard !skeleton.isEmpty, skeleton.allSatisfy({ $0 == "L" }),
      let width = skeletonFields.classWidths["month"], width >= 3, width <= 5
    else { return false }
    // The matched pattern's month must be a numeric format month (width 1–2),
    // not already a name (width 3–5). Count the `M`/`L` run in the pattern.
    var monthWidth = 0
    for c in matchedPattern {
      if c == "M" || c == "L" { monthWidth += 1 } else if c.isLetter { break }
    }
    return monthWidth >= 1 && monthWidth <= 2
  }

  /// The stand-alone month NAME for `fields` at `width` (3–5), localized.
  private func standAloneMonthName(fields: CalendarFields, width: Int) -> String? {
    guard width >= 3, width <= 5 else { return nil }
    return formatMonth(fields.month, width: width, standAlone: true)
  }

  /// Format an era (AD/BC) with its width. Width 1–3: the abbreviated name;
  /// 4: the wide name; 5: the narrow name. The locale's era names from the
  /// CLDR data.
  private func formatEra(_ era: Int, width: Int) -> String {
    let names = localeData.eraNames
    // era 0 = BC, era 1 = AD.
    switch width {
    case 4:
      return era == 1 ? names.ad.wide : names.bc.wide
    case 5:
      return era == 1 ? names.ad.narrow : names.bc.narrow
    default:
      return era == 1 ? names.ad.abbreviated : names.bc.abbreviated
    }
  }

  /// Format a day period (am/pm) with its width. Width 1–3: the abbreviated
  /// form; 4: the wide form; 5: the narrow form. The locale's day-period
  /// names.
  private func formatDayPeriod(_ dayPeriod: Int, width: Int) -> String {
    let isAM = dayPeriod == 0
    let names = isAM ? localeData.dayPeriodNames.am : localeData.dayPeriodNames.pm
    switch width {
    case 5:
      return names.narrow
    case 4:
      return names.wide
    default:
      return names.abbreviated
    }
  }

  /// Format the flexible day period (`B`) for an hour (0–23). The locale's
  /// day-period rule set (the CLDR `dayPeriods` supplemental) gives the hour
  /// ranges: each period has a `_from`/`_before` range (or an `_at` instant),
  /// and the hour selects the period whose range contains it. The period's name
  /// comes from the locale's day-period names (the `format` context, wide
  /// width). Returns "" when the locale has no rule set.
  private func formatFlexibleDayPeriod(hour: Int, width: Int, patternHasMinute: Bool = false, patternHasSecond: Bool = false) -> String {
    let rules = GeneratedSupplemental.dayPeriodRules
    // The locale's rule set. The 'root' locale and locales with no rule set fall
    // back to the am/pm day period (the `a` field), not to English.
    let base = String(locale.split(separator: "-").first ?? "")
    let ruleSet = (rules[locale] as? [String: Any]) ?? (rules[base] as? [String: Any])
    guard let ruleSet = ruleSet, !ruleSet.isEmpty else {
      // No rule set: the am/pm day period (hour < 12 = am, else pm).
      let dayPeriod = hour < 12 ? 0 : 1
      return formatDayPeriod(dayPeriod, width: width)
    }
    // Find the period whose range contains the hour. The `_from`/`_before`
    // ranges take precedence over the `_at` instants (a `_from` range that
    // covers the hour wins over an `_at` point at the same time, e.g. English
    // "morning1" 00:00–11:59 over "midnight" at 00:00).
    var selected: String?
    // First pass: the `_from`/`_before` ranges. A range that wraps midnight
    // (from > before, e.g. Hebrew night1 22:00–03:00) matches hour >= from OR
    // hour < before.
    for (period, rule) in ruleSet {
      guard let rule = rule as? [String: Any] else { continue }
      guard let from = rule["_from"] as? String else { continue }
      let before = rule["_before"] as? String ?? "24:00"
      let fromHour = Int(from.prefix(2)) ?? 0
      let beforeHour = Int(before.prefix(2)) ?? 24
      let inRange: Bool
      if fromHour <= beforeHour {
        inRange = hour >= fromHour && hour < beforeHour
      } else {
        // Wraps midnight.
        inRange = hour >= fromHour || hour < beforeHour
      }
      if inRange {
        selected = period
        break
      }
    }
    // Second pass: the `_at` instants (midnight, noon), when no range matched.
    if selected == nil {
      for (period, rule) in ruleSet {
        guard let rule = rule as? [String: Any] else { continue }
        guard let at = rule["_at"] as? String else { continue }
        let atHour = Int(at.prefix(2)) ?? -1
        if hour == atHour {
          selected = period
          break
        }
      }
    }
    // The ICU fixed noon check (hour==12 && minute==0 && second==0 &&
    // hasNoon()) uses minute/second = 0 when the pattern carries no minute or
    // second field (ICU's `minute = 0; if (fHasMinute) minute = cal.get(...)`).
    // So on a minute-less pattern (B, Bh, EBh) the check passes for the whole
    // hour 12 and the B field renders "noon"; on a pattern WITH a minute or
    // second field (Bhm, Bhms, EBhm, EBhms) the check fails at 12:33 and falls
    // through to the range match (afternoon). Verified (PyICU 79.1): th
    // Bh/B = "เที่ยง" (noon) but Bhm/Bhms = "ในตอนบ่าย" (afternoon) at 12:33
    // JST. The midnight `_at` does NOT behave this way (ICU gives "in the
    // morning" at hour 0, not "midnight"), so the override is noon-only. The
    // de-style locales with no noon day period keep the range match.
    if hour == 12 && !patternHasMinute && !patternHasSecond {
      for (period, rule) in ruleSet {
        guard let rule = rule as? [String: Any] else { continue }
        guard let at = rule["_at"] as? String else { continue }
        if period == "noon" && (Int(at.prefix(2)) ?? -1) == 12 {
          selected = "noon"
          break
        }
      }
    }
    guard let period = selected else { return "" }
    // The period's name from the locale's day-period names. The `B` field uses
    // the abbreviated form (width 1–3), the wide form (width 4), or the narrow
    // form (width 5), like the am/pm field.
    let dayPeriods = localeData.dayPeriodsRaw?["format"] as? [String: Any]
    let section: [String: String]?
    switch width {
    case 5:
      section = dayPeriods?["narrow"] as? [String: String]
    case 4:
      section = dayPeriods?["wide"] as? [String: String]
    default:
      section = dayPeriods?["abbreviated"] as? [String: String]
    }
    return section?[period] ?? ""
  }

  /// Format a quarter with its width. Width 1–2: the number (padded); 3: the
  /// abbreviated name; 4: the wide name; 5: the narrow name. The stand-alone
  /// flag selects the stand-alone names.
  private func formatQuarter(_ quarter: Int, width: Int, standAlone: Bool) -> String {
    let names = standAlone ? localeData.standAloneQuarterNames : localeData.quarterNames
    switch width {
    case 1:
      return String(quarter)
    case 2:
      return String(format: "%02d", quarter)
    case 3:
      return names.count >= quarter ? names[quarter - 1].abbreviated : String(quarter)
    case 4:
      return names.count >= quarter ? names[quarter - 1].wide : String(quarter)
    case 5:
      return names.count >= quarter ? names[quarter - 1].narrow : String(quarter)
    default:
      return String(quarter)
    }
  }

  /// Format a weekday with its width. The `E` field gives names at every
  /// width (abbreviated at 1–3, wide at 4, narrow at 5); the `c` field gives
  /// a 1-based day-of-week number at widths 1–2 and names at 3–5. The number
  /// counts from the locale's first day (the first day is 1).
  private func formatWeekday(_ fields: CalendarFields, width: Int, absolute: Int, firstDayOfWeek: Int, standalone: Bool) -> String {
    let names = standalone ? localeData.standAloneDayNames : localeData.dayNames
    // The 1-based day-of-week number from the locale's first day: the first
    // day of the week is 1, so Thursday in a Sunday-first locale is 5.
    let dowFromFirst = ((absolute - firstDayOfWeek + 7) % 7) + 1
    // The `c` field's widths 1–2 are the numeric form; `E`'s widths 1–3 are
    // the abbreviated name.
    if standalone && width <= 2 {
      return String(dowFromFirst)
    }
    switch width {
    case 1, 2, 3:
      return names.count >= absolute + 1 ? names[absolute].abbreviated : String(dowFromFirst)
    case 4:
      return names.count >= absolute + 1 ? names[absolute].wide : String(dowFromFirst)
    default:
      // Width 5 and beyond: the narrow name. CLDR data occasionally carries a
      // weekday run wider than 5 (e.g. Norwegian "cccccc"); those cap at the
      // narrow form rather than falling back to the number.
      return names.count >= absolute + 1 ? names[absolute].narrow : String(dowFromFirst)
    }
  }

  /// Pad a number to at least `min` digits, within `width`.
  private func pad(_ value: Int, width: Int, min: Int) -> String {
    let digits = max(width, min)
    return String(format: "%0*d", digits, value)
  }

  /// An era/month/weekday name with its width forms.
  struct Name {
    let wide: String
    let abbreviated: String
    let narrow: String
  }

  /// Pad or truncate a name to its width (M1: the name is the same for every
  /// width; M2 uses the locale's narrow/abbreviated forms).
  private func padOrName(_ name: String, width: Int, wide: String) -> String {
    switch width {
    case 5: return wide // narrow (M1: same as wide)
    case 1, 2, 3: return wide // abbreviated (M1: same as wide)
    default: return wide
    }
  }
}

/// The locale's date names (months, days, eras), read from the generated
/// tables. M1 provides English names; M2 reads the locale's CLDR data.
struct LocaleDateData {
  let monthNames: [PatternFormatter.Name]
  let dayNames: [PatternFormatter.Name]
  /// The stand-alone month names (the `L` field), which differ from the
  /// format month names (the `M` field) in some locales.
  let standAloneMonthNames: [PatternFormatter.Name]
  /// The stand-alone day names (the `c` field), which differ from the format
  /// day names (the `E` field) in some locales (e.g. Polish: "w"/"W").
  let standAloneDayNames: [PatternFormatter.Name]
  /// The quarter names (wide, abbreviated, narrow), indexed by quarter (1–4).
  let quarterNames: [PatternFormatter.Name]
  /// The stand-alone quarter names (the `QQQQQ` field), which differ from the
  /// format quarter names (the `QQQQ` field) in some locales.
  let standAloneQuarterNames: [PatternFormatter.Name]
  /// The day-period names (am/pm), wide and narrow.
  let dayPeriodNames: (am: PatternFormatter.Name, pm: PatternFormatter.Name)
  /// The locale's raw day-periods data (the `format`/`stand-alone` contexts with
  /// the wide/abbreviated/narrow names), for the `B` flexible day period's period
  /// names (midnight, morning1, noon, …).
  let dayPeriodsRaw: [String: Any]?
  /// The era names (AD/BC), wide, abbreviated, and narrow.
  let eraNames: (ad: PatternFormatter.Name, bc: PatternFormatter.Name)
  /// The locale's time zone names (zone, metazone, gmtFormat), read from the
  /// generated CLDR tables. Used by the `z` and `v` fields (M3).
  let timeZoneNames: [String: Any]?
  /// The locale's territory display names (DE → "Germany"), read from the generated
  /// CLDR tables. Used by the `v` field's country/exemplar fallback (M3).
  let territories: [String: String]?
  /// The locale's default numbering system (e.g. "latn", "arabext", "mymr"),
  /// used to convert digits in the formatted output (M2).
  let numberingSystem: String
  /// The date style patterns (full, long, medium, short), keyed by style.
  let dateFormats: [String: String]
  /// The time style patterns (full, long, medium, short), keyed by style.
  let timeFormats: [String: String]
  /// The date-time combining patterns and their appendItems/availableFormats.
  let dateTimeFormats: [String: Any]?
  /// The atTime combining patterns (standard and alternate), keyed by style.
  let atTime: [String: Any]?
  /// The date field display names ("quarter", "Quartal", …), read from the
  /// generated CLDR tables (`dateFields.json`). Used by the synthesized
  /// year/quarter skeletons (M3).
  let dateFields: [String: Any]?

  /// The English date data (the fallback until the locale tables are wired).
  static let english = LocaleDateData(
    monthNames: [
      .init(wide: "January", abbreviated: "Jan", narrow: "J"),
      .init(wide: "February", abbreviated: "Feb", narrow: "F"),
      .init(wide: "March", abbreviated: "Mar", narrow: "M"),
      .init(wide: "April", abbreviated: "Apr", narrow: "A"),
      .init(wide: "May", abbreviated: "May", narrow: "M"),
      .init(wide: "June", abbreviated: "Jun", narrow: "J"),
      .init(wide: "July", abbreviated: "Jul", narrow: "J"),
      .init(wide: "August", abbreviated: "Aug", narrow: "A"),
      .init(wide: "September", abbreviated: "Sep", narrow: "S"),
      .init(wide: "October", abbreviated: "Oct", narrow: "O"),
      .init(wide: "November", abbreviated: "Nov", narrow: "N"),
      .init(wide: "December", abbreviated: "Dec", narrow: "D"),
    ],
    dayNames: [
      .init(wide: "Sunday", abbreviated: "Sun", narrow: "S"),
      .init(wide: "Monday", abbreviated: "Mon", narrow: "M"),
      .init(wide: "Tuesday", abbreviated: "Tue", narrow: "T"),
      .init(wide: "Wednesday", abbreviated: "Wed", narrow: "W"),
      .init(wide: "Thursday", abbreviated: "Thu", narrow: "T"),
      .init(wide: "Friday", abbreviated: "Fri", narrow: "F"),
      .init(wide: "Saturday", abbreviated: "Sat", narrow: "S"),
    ],
    standAloneMonthNames: [
      .init(wide: "January", abbreviated: "Jan", narrow: "J"),
      .init(wide: "February", abbreviated: "Feb", narrow: "F"),
      .init(wide: "March", abbreviated: "Mar", narrow: "M"),
      .init(wide: "April", abbreviated: "Apr", narrow: "A"),
      .init(wide: "May", abbreviated: "May", narrow: "M"),
      .init(wide: "June", abbreviated: "Jun", narrow: "J"),
      .init(wide: "July", abbreviated: "Jul", narrow: "J"),
      .init(wide: "August", abbreviated: "Aug", narrow: "A"),
      .init(wide: "September", abbreviated: "Sep", narrow: "S"),
      .init(wide: "October", abbreviated: "Oct", narrow: "O"),
      .init(wide: "November", abbreviated: "Nov", narrow: "N"),
      .init(wide: "December", abbreviated: "Dec", narrow: "D"),
    ],
    standAloneDayNames: [
      .init(wide: "Sunday", abbreviated: "Sun", narrow: "S"),
      .init(wide: "Monday", abbreviated: "Mon", narrow: "M"),
      .init(wide: "Tuesday", abbreviated: "Tue", narrow: "T"),
      .init(wide: "Wednesday", abbreviated: "Wed", narrow: "W"),
      .init(wide: "Thursday", abbreviated: "Thu", narrow: "T"),
      .init(wide: "Friday", abbreviated: "Fri", narrow: "F"),
      .init(wide: "Saturday", abbreviated: "Sat", narrow: "S"),
    ],
    quarterNames: [
      .init(wide: "1st quarter", abbreviated: "Q1", narrow: "1"),
      .init(wide: "2nd quarter", abbreviated: "Q2", narrow: "2"),
      .init(wide: "3rd quarter", abbreviated: "Q3", narrow: "3"),
      .init(wide: "4th quarter", abbreviated: "Q4", narrow: "4"),
    ],
    standAloneQuarterNames: [
      .init(wide: "1st quarter", abbreviated: "Q1", narrow: "1"),
      .init(wide: "2nd quarter", abbreviated: "Q2", narrow: "2"),
      .init(wide: "3rd quarter", abbreviated: "Q3", narrow: "3"),
      .init(wide: "4th quarter", abbreviated: "Q4", narrow: "4"),
    ],
    dayPeriodNames: (
      am: .init(wide: "AM", abbreviated: "AM", narrow: "a"),
      pm: .init(wide: "PM", abbreviated: "PM", narrow: "p")
    ),
    dayPeriodsRaw: nil,
    eraNames: (
      ad: .init(wide: "Anno Domini", abbreviated: "AD", narrow: "A"),
      bc: .init(wide: "Before Christ", abbreviated: "BC", narrow: "B")
    ),
    timeZoneNames: nil,
    territories: nil,
    numberingSystem: "latn",
    dateFormats: [
      "full": "EEEE, MMMM d, y",
      "long": "MMMM d, y",
      "medium": "MMM d, y",
      "short": "M/d/yy",
    ],
    timeFormats: [
      "full": "h:mm:ss a zzzz",
      "long": "h:mm:ss a z",
      "medium": "h:mm:ss a",
      "short": "h:mm a",
    ],
    dateTimeFormats: nil,
    atTime: nil,
    dateFields: nil
  )

  /// The 'root' locale's date data. The root locale is not a real locale; ICU
  /// synthesizes it with placeholder month names ("M01"–"M12") and abbreviated
  /// forms at the wide widths. This fallback matches that behavior so the root
  /// fixture cases format consistently.
  static let root = LocaleDateData(
    monthNames: [
      .init(wide: "M01", abbreviated: "M01", narrow: "1"),
      .init(wide: "M02", abbreviated: "M02", narrow: "2"),
      .init(wide: "M03", abbreviated: "M03", narrow: "3"),
      .init(wide: "M04", abbreviated: "M04", narrow: "4"),
      .init(wide: "M05", abbreviated: "M05", narrow: "5"),
      .init(wide: "M06", abbreviated: "M06", narrow: "6"),
      .init(wide: "M07", abbreviated: "M07", narrow: "7"),
      .init(wide: "M08", abbreviated: "M08", narrow: "8"),
      .init(wide: "M09", abbreviated: "M09", narrow: "9"),
      .init(wide: "M10", abbreviated: "M10", narrow: "10"),
      .init(wide: "M11", abbreviated: "M11", narrow: "11"),
      .init(wide: "M12", abbreviated: "M12", narrow: "12"),
    ],
    dayNames: [
      .init(wide: "Sun", abbreviated: "Sun", narrow: "S"),
      .init(wide: "Mon", abbreviated: "Mon", narrow: "M"),
      .init(wide: "Tue", abbreviated: "Tue", narrow: "T"),
      .init(wide: "Wed", abbreviated: "Wed", narrow: "W"),
      .init(wide: "Thu", abbreviated: "Thu", narrow: "T"),
      .init(wide: "Fri", abbreviated: "Fri", narrow: "F"),
      .init(wide: "Sat", abbreviated: "Sat", narrow: "S"),
    ],
    standAloneMonthNames: [
      .init(wide: "M01", abbreviated: "M01", narrow: "1"),
      .init(wide: "M02", abbreviated: "M02", narrow: "2"),
      .init(wide: "M03", abbreviated: "M03", narrow: "3"),
      .init(wide: "M04", abbreviated: "M04", narrow: "4"),
      .init(wide: "M05", abbreviated: "M05", narrow: "5"),
      .init(wide: "M06", abbreviated: "M06", narrow: "6"),
      .init(wide: "M07", abbreviated: "M07", narrow: "7"),
      .init(wide: "M08", abbreviated: "M08", narrow: "8"),
      .init(wide: "M09", abbreviated: "M09", narrow: "9"),
      .init(wide: "M10", abbreviated: "M10", narrow: "10"),
      .init(wide: "M11", abbreviated: "M11", narrow: "11"),
      .init(wide: "M12", abbreviated: "M12", narrow: "12"),
    ],
    standAloneDayNames: [
      .init(wide: "Sun", abbreviated: "Sun", narrow: "S"),
      .init(wide: "Mon", abbreviated: "Mon", narrow: "M"),
      .init(wide: "Tue", abbreviated: "Tue", narrow: "T"),
      .init(wide: "Wed", abbreviated: "Wed", narrow: "W"),
      .init(wide: "Thu", abbreviated: "Thu", narrow: "T"),
      .init(wide: "Fri", abbreviated: "Fri", narrow: "F"),
      .init(wide: "Sat", abbreviated: "Sat", narrow: "S"),
    ],
    quarterNames: [
      .init(wide: "Q1", abbreviated: "Q1", narrow: "1"),
      .init(wide: "Q2", abbreviated: "Q2", narrow: "2"),
      .init(wide: "Q3", abbreviated: "Q3", narrow: "3"),
      .init(wide: "Q4", abbreviated: "Q4", narrow: "4"),
    ],
    standAloneQuarterNames: [
      .init(wide: "Q1", abbreviated: "Q1", narrow: "1"),
      .init(wide: "Q2", abbreviated: "Q2", narrow: "2"),
      .init(wide: "Q3", abbreviated: "Q3", narrow: "3"),
      .init(wide: "Q4", abbreviated: "Q4", narrow: "4"),
    ],
    dayPeriodNames: (
      am: .init(wide: "AM", abbreviated: "AM", narrow: "AM"),
      pm: .init(wide: "PM", abbreviated: "PM", narrow: "PM")
    ),
    dayPeriodsRaw: nil,
    eraNames: (
      ad: .init(wide: "CE", abbreviated: "CE", narrow: "CE"),
      bc: .init(wide: "BCE", abbreviated: "BCE", narrow: "BCE")
    ),
    timeZoneNames: nil,
    territories: nil,
    numberingSystem: "latn",
    dateFormats: [
      "full": "EEEE, MMMM d, y",
      "long": "MMMM d, y",
      "medium": "MMM d, y",
      "short": "M/d/yy",
    ],
    timeFormats: [
      "full": "h:mm:ss a zzzz",
      "long": "h:mm:ss a z",
      "medium": "h:mm:ss a",
      "short": "h:mm a",
    ],
    dateTimeFormats: nil,
    atTime: nil,
    dateFields: nil
  )
}