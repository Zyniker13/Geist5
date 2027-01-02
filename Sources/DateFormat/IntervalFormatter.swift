// IntervalFormatter.swift — Sources/DateFormat
//
// Formats a date/time interval (a "from" and "to" instant) for a locale, from
// the vendored CLDR `intervalFormats` data (ROADMAP M4). The algorithm follows
// ICU's `DateIntervalFormat` (icu4j `DateIntervalFormat.java` / ICU4C
// `dateintervalformat.cpp`):
//
// 1. Find the largest calendar field that differs between the two instants
//    (era, year, month, day, am/pm, hour, minute, second). When none differ,
//    the interval is a single date and the from-date is formatted with the
//    skeleton's best pattern.
// 2. Look up the locale's interval pattern for that greatest-difference field
//    letter (the CLDR `intervalFormats[<skeleton>][<letter>]` entry). The
//    pattern is split into its first and second part at the first repeated
//    pattern letter (ICU's `splitPatternInto2Part`), the first part formatted
//    with the from-date and the second with the to-date.
// 3. When the locale has no pattern for that field, fall back to the locale's
//    `intervalFormatFallback` ("{0} – {1}") with both dates formatted with the
//    skeleton's best pattern.
//
// The greatest-difference field letters map to the CLDR interval-pattern keys:
// era→"G", year→"y", month→"M", day→"d", am/pm→"a", hour→"h", minute→"m",
// second→"s".

/// Formats a date/time interval for a locale, from the CLDR intervalFormats data.
struct IntervalFormatter {
  let localeData: LocaleDateData
  let locale: String
  let firstDayOfWeek: Int
  let timeZone: String

  /// Whether the locale prefers the 24-hour cycle (its time format uses "H").
  var prefers24Hour: Bool {
    if locale == "root" { return false }
    let medium = localeData.timeFormats["medium"] ?? localeData.timeFormats["full"] ?? "h:mm:ss a"
    return medium.contains("H") && !medium.contains("a")
  }

  /// The CLDR interval-pattern key for a greatest-difference calendar field.
  /// Mirrors ICU's `DateIntervalInfo.CALENDAR_FIELD_TO_PATTERN_LETTER`.
  static func patternLetter(for field: IntervalField) -> String {
    switch field {
    case .era: return "G"
    case .year: return "y"
    case .month: return "M"
    case .day: return "d"
    case .ampm: return "a"
    case .hour: return "h"
    case .minute: return "m"
    case .second: return "s"
    }
  }

  /// The greatest-difference calendar field between two instants, or nil when
  /// the two instants are identical to the second (a single-date interval). The
  /// order matches ICU's `formatImpl`: era, year, month, day, am/pm, hour,
  /// minute, second. ICU collapses an interval to a single date only when ALL
  /// these fields are equal; a time-only skeleton on the same day still breaks
  /// on the hour/minute/second.
  static func greatestDifference(from: CalendarFields, to: CalendarFields) -> IntervalField? {
    if from.era != to.era { return .era }
    if from.year != to.year { return .year }
    if from.month != to.month { return .month }
    if from.day != to.day { return .day }
    if from.dayPeriod != to.dayPeriod { return .ampm }
    if from.hour != to.hour { return .hour }
    if from.minute != to.minute { return .minute }
    if from.second != to.second { return .second }
    return nil
  }

  /// Format the interval [fromInstant, toInstant] (seconds since 1970 UTC) with
  /// the skeleton's best pattern and the locale's intervalFormats data.
  func format(fromInstant: Int, toInstant: Int, skeleton: String) -> String {
    let fromOffset = TimeZones.offset(zone: timeZone, at: fromInstant)
    let toOffset = TimeZones.offset(zone: timeZone, at: toInstant)
    let fromFields = CalendarMath.fields(
      utcSeconds: fromInstant, offsetSeconds: fromOffset,
      firstDayOfWeek: firstDayOfWeek, minimalDays: 1
    )
    let toFields = CalendarMath.fields(
      utcSeconds: toInstant, offsetSeconds: toOffset,
      firstDayOfWeek: firstDayOfWeek, minimalDays: 1
    )

    let formatter = PatternFormatter(
      localeData: localeData, locale: locale, firstDayOfWeek: firstDayOfWeek,
      timeZone: timeZone, instant: fromInstant
    )

    // 1. The largest differing field. Nil means a single date.
    guard let field = IntervalFormatter.greatestDifference(from: fromFields, to: toFields) else {
      // Single date: format the from-date with the skeleton's best pattern.
      return formatter.formatSkeleton(fromFields, skeleton: skeleton)
    }

    // 2. The locale's interval pattern for this greatest-difference field.
    let intervalFormats = (localeData.dateTimeFormats?["intervalFormats"] as? [String: Any]) ?? [:]
    // The hour interval-pattern letter depends on the skeleton's hour field: the
    // 24-hour skeletons (Hm, Hms, …) use "H", the 12-hour skeletons (hm, hms, …)
    // use "h". ICU's CALENDAR_FIELD_TO_PATTERN_LETTER maps HOUR_OF_DAY to "H" and
    // HOUR to "h"; the greatest-difference hour field maps to the skeleton's hour
    // letter. Verified (ICU4C 79.1): the da Hm intervalFormats key is "H"
    // ("HH.mm–HH.mm"), not "h", so looking up "h" misses it.
    var letter = IntervalFormatter.patternLetter(for: field)
    if field == .hour {
      letter = skeleton.contains("H") ? "H" : "h"
    }
    var skeletonPatterns = intervalFormats[skeleton] as? [String: String]
    var intervalPattern = skeletonPatterns?[letter]

    // When the skeleton has no intervalFormats of its own, ICU finds the best
    // match skeleton (the intervalFormats key whose field CLASSES equal the
    // skeleton's, closest widths, smallest key on ties) and uses its interval
    // pattern with the field widths adjusted to the skeleton (ICU
    // genIntervalPattern + adjustFieldWidth). Verified (ICU4C 79.1): yMMMMd has
    // no intervalFormats, so ICU uses the yMMMd "d" pattern "d–d MMM y" with
    // the month extended to MMMM, giving ar "1–2 يناير 1970".
    if intervalPattern == nil {
      if let (bestKey, bestPatternForField) = IntervalFormatter.bestMatchSkeletonIntervalPattern(
        skeleton: skeleton, letter: letter, intervalFormats: intervalFormats,
        formatter: formatter
      ) {
        // Adjust the best match pattern's field widths to the skeleton's widths.
        intervalPattern = IntervalFormatter.adjustIntervalPatternWidths(
          bestPatternForField, fromKey: bestKey, toSkeleton: skeleton, formatter: formatter
        )
        skeletonPatterns = nil
      }
    }

    // ICU's genIntervalPattern field-letter prepend (exact-key form). When the
    // skeleton (or its best match) still has no interval pattern for the
    // greatest-difference field AND the field is NOT already in the skeleton, ICU
    // prepends the field's letter to the skeleton and looks up the EXTENDED
    // skeleton's interval pattern. Verified (ICU4C 79.1): the en Md skeleton has
    // intervalFormats keys "d" and "M" but no "y"; for a year difference ICU
    // looks up the extended skeleton "yMd" and finds its "y" pattern
    // "M/d/y – M/d/y", giving "1/1/1970 – 1/1/1971" instead of dropping the
    // year. This uses an EXACT key match on the extended skeleton (not the loose
    // field-class best-match above, which mismatches extended skeletons like
    // "yGyMMM" against "GyM" and regresses): the extended skeleton "yMd" is
    // itself an intervalFormats key whose widths already match, so no width
    // adjustment is needed. The guard matters: a skeleton that ALREADY carries
    // the field (ar GyMMM with a month difference) must NOT prepend.
    if intervalPattern == nil && !IntervalFormatter.skeletonContains(skeleton: skeleton, letter: letter) {
      let extendedSkeleton = letter + skeleton
      if let extendedPatterns = intervalFormats[extendedSkeleton] as? [String: String],
        let extendedPattern = extendedPatterns[letter]
      {
        intervalPattern = extendedPattern
        skeletonPatterns = nil
      }
    }

    if let intervalPattern {
      // Split the pattern into its first and second part at the first repeated
      // pattern letter (ICU's splitPatternInto2Part), then format each part
      // with the corresponding date.
      let splitPoint = IntervalFormatter.splitPatternInto2Part(intervalPattern)
      let chars = Array(intervalPattern)
      let firstPart = String(chars[0..<splitPoint])
      let secondPart = splitPoint < chars.count ? String(chars[splitPoint...]) : ""
      var out = ""
      out += formatter.formatPattern(firstPart, fields: fromFields)
      if !secondPart.isEmpty {
        out += formatter.formatPattern(secondPart, fields: toFields)
      }
      return out
    }

    // No interval pattern for this greatest-difference field. ICU's
    // isFieldUnitIgnored: when the field is FINER (smaller) than every field in
    // the skeleton's best pattern, the field is ignored and the interval is a
    // single date (the from-date formatted with the skeleton's best pattern).
    // Otherwise the locale's intervalFormatFallback is used with both dates.
    let bestPattern = formatter.bestPatternForSkeleton(skeleton)
    if IntervalFormatter.isFieldUnitIgnored(bestPattern, field: field) {
      return formatter.formatSkeleton(fromFields, skeleton: skeleton)
    }

    // The same-day TIME range case for a date+time composite skeleton (ICU's
    // fallbackFormat formatDatePlusTimeRange). When the greatest-difference field
    // is a TIME field (ampm/hour/minute/second) and the skeleton is a date+time
    // composite (it has both date and time fields), ICU shows the single date
    // once, then the time range: the time range is formatted with the skeleton's
    // time fields' interval pattern, the date with the skeleton's date fields'
    // best pattern, and the two combined with the locale's dateTimeFormats
    // combining pattern ({1} is the date, {0} is the time range). Verified
    // (ICU4C 79.1): en yMdhm [0,3600] = "1/1/1970, 12:00 – 1:00 AM" (the en yMd
    // "M/d/y" + the en dateTimeFormats "{1}, {0}" + the en hm time range
    // "h:mm – h:mm a"), ja yMdhm [0,3600] = "1970/1/1 午前0時00分～1時00分".
    if !IntervalFormatter.isDateField(field) && IntervalFormatter.isDateTimeComposite(skeleton) {
      if let text = IntervalFormatter.datePlusTimeRange(
        skeleton: skeleton, field: field, letter: letter,
        fromFields: fromFields, toFields: toFields,
        intervalFormats: intervalFormats, formatter: formatter
      ) {
        return text
      }
    }

    // The date+time interval fallback (ICU's genSeparateDateTimePtn date+time
    // concatenation). When the greatest-difference field is a DATE field and the
    // skeleton is TIME-ONLY (its best pattern carries no date field), ICU formats
    // each end with the full date+time: the locale's yMd best pattern combined
    // with the skeleton's time pattern via the locale's dateTimeFormats combining
    // pattern, joined by the locale's intervalFormatFallback. Verified (ICU4C
    // 79.1): en hm [0,86400] = "1/1/1970, 12:00 AM – 1/2/1970, 12:00 AM" (the en
    // yMd "M/d/y" + the en dateTimeFormats "{1}, {0}" + the en hm "h:mm a"), ja
    // hm [0,86400] = "1970/1/1 午前0:00～1970/1/2 午前0:00" (the ja yMd "y/M/d" +
    // the ja "{1} {0}" + the ja hm "aK:mm", joined by the ja "～").
    if IntervalFormatter.isDateField(field) && IntervalFormatter.isTimeOnlyPattern(bestPattern) {
      if let dateTimeFormat = IntervalFormatter.dateDateTimePattern(
        localeData: localeData, locale: locale, timePattern: bestPattern,
        formatter: formatter
      ) {
        let fromText = formatter.formatPattern(dateTimeFormat, fields: fromFields)
        let toText = formatter.formatPattern(dateTimeFormat, fields: toFields)
        let fallback = (intervalFormats["intervalFormatFallback"] as? String) ?? "{0} – {1}"
        return applyFallback(fallback, first: fromText, second: toText)
      }
    }

    // Fallback: the locale's intervalFormatFallback with both dates formatted
    // with the skeleton's best pattern.
    let fallback = (intervalFormats["intervalFormatFallback"] as? String) ?? "{0} – {1}"
    let fromText = formatter.formatSkeleton(fromFields, skeleton: skeleton)
    let toText = formatter.formatSkeleton(toFields, skeleton: skeleton)
    return applyFallback(fallback, first: fromText, second: toText)
  }

  /// Whether the field is a DATE field (era, year, month, or day), the fields
  /// that trigger ICU's date+time interval concatenation.
  static func isDateField(_ field: IntervalField) -> Bool {
    switch field {
    case .era, .year, .month, .day: return true
    case .ampm, .hour, .minute, .second: return false
    }
  }

  /// Whether a pattern is TIME-ONLY (carries an hour/minute/second/day-period
  /// field but no date field). The date+time interval concatenation applies only
  /// to time-only skeletons (a skeleton with a date field uses its own interval
  /// pattern or the plain fallback).
  static func isTimeOnlyPattern(_ pattern: String) -> Bool {
    var hasTime = false
    var hasDate = false
    var inQuote = false
    var i = pattern.startIndex
    while i < pattern.endIndex {
      let ch = pattern[i]
      if ch == "'" {
        let next = pattern.index(after: i)
        if next < pattern.endIndex && pattern[next] == "'" {
          i = pattern.index(after: next)
        } else {
          inQuote.toggle()
        }
      } else if !inQuote {
        switch ch {
        case "y", "M", "L", "d", "D", "E", "c", "G", "Q", "q", "w", "W", "u", "F", "g", "e":
          hasDate = true
        case "h", "H", "K", "k", "m", "s", "S", "a", "b", "B", "v", "z", "Z", "O", "X", "x", "V":
          hasTime = true
        default:
          break
        }
      }
      i = pattern.index(after: i)
    }
    return hasTime && !hasDate
  }

  /// Whether a skeleton is a date+time composite (it carries both a date field
  /// and a time field), used by the same-day TIME range case.
  static func isDateTimeComposite(_ skeleton: String) -> Bool {
    var hasDate = false
    var hasTime = false
    var i = skeleton.startIndex
    while i < skeleton.endIndex {
      let ch = skeleton[i]
      if ch.isLetter {
        switch ch {
        case "y", "M", "L", "d", "D", "E", "c", "G", "Q", "q", "w", "W", "u", "F", "g", "e":
          hasDate = true
        case "h", "H", "K", "k", "m", "s", "S", "a", "b", "B", "v", "z", "Z", "O", "X", "x", "V":
          hasTime = true
        default:
          break
        }
      }
      i = skeleton.index(after: i)
    }
    return hasDate && hasTime
  }

  /// The same-day TIME range for a date+time composite skeleton (ICU's
  /// fallbackFormat formatDatePlusTimeRange): the single date formatted with the
  /// skeleton's date fields' best pattern, the time range formatted with the
  /// skeleton's time fields' interval pattern for the greatest-difference field,
  /// and the two combined with the locale's dateTimeFormats combining pattern
  /// ({1} is the date, {0} is the time range). Returns nil when the skeleton is
  /// not a date+time composite or the time part has no interval pattern.
  static func datePlusTimeRange(
    skeleton: String, field: IntervalField, letter: String,
    fromFields: CalendarFields, toFields: CalendarFields,
    intervalFormats: [String: Any], formatter: PatternFormatter
  ) -> String? {
    // Split the skeleton into the date skeleton and the time skeleton.
    var dateSkeleton = ""
    var timeSkeleton = ""
    var i = skeleton.startIndex
    while i < skeleton.endIndex {
      let ch = skeleton[i]
      guard ch.isLetter else {
        i = skeleton.index(after: i)
        continue
      }
      var width = 0
      var runEnd = i
      while runEnd < skeleton.endIndex && skeleton[runEnd] == ch {
        width += 1
        runEnd = skeleton.index(after: runEnd)
      }
      let run = String(repeating: ch, count: width)
      switch ch {
      case "y", "M", "L", "d", "D", "E", "c", "G", "Q", "q", "w", "W", "u", "F", "g", "e":
        dateSkeleton += run
      case "h", "H", "K", "k", "m", "s", "S", "a", "b", "B", "v", "z", "Z", "O", "X", "x", "V":
        timeSkeleton += run
      default:
        break
      }
      i = runEnd
    }
    guard !dateSkeleton.isEmpty, !timeSkeleton.isEmpty else { return nil }
    // The time range: the time skeleton's interval pattern for the
    // greatest-difference field. The hour letter follows the time skeleton's
    // hour field (H for 24-hour, h for 12-hour).
    var timeLetter = letter
    if field == .hour {
      timeLetter = timeSkeleton.contains("H") ? "H" : "h"
    }
    guard let timeRange = timeIntervalPattern(
      timeSkeleton: timeSkeleton, letter: timeLetter,
      intervalFormats: intervalFormats, formatter: formatter
    ) else {
      return nil
    }
    // Split the time range pattern into its first and second part and format
    // each with the corresponding instant.
    let splitPoint = splitPatternInto2Part(timeRange)
    let chars = Array(timeRange)
    let firstPart = String(chars[0..<splitPoint])
    let secondPart = splitPoint < chars.count ? String(chars[splitPoint...]) : ""
    var timeText = formatter.formatPattern(firstPart, fields: fromFields)
    if !secondPart.isEmpty {
      timeText += formatter.formatPattern(secondPart, fields: toFields)
    }
    // The single date: the date skeleton's best pattern.
    let datePattern = formatter.bestPatternForSkeleton(dateSkeleton)
    guard !datePattern.isEmpty else { return nil }
    let dateText = formatter.formatPattern(datePattern, fields: fromFields)
    // Combine with the locale's dateTimeFormats combining pattern ({1} is the
    // date, {0} is the time range).
    guard let dateTimeFormats = formatter.localeData.dateTimeFormats,
      let combining = dateTimeFormats["short"] as? String
    else {
      return nil
    }
    return combining
      .replacingOccurrences(of: "{1}", with: dateText)
      .replacingOccurrences(of: "{0}", with: timeText)
  }

  /// The time skeleton's interval pattern for a greatest-difference field, using
  /// the locale's intervalFormats (the time skeleton's own patterns, or the best
  /// match skeleton's with the field widths adjusted).
  static func timeIntervalPattern(
    timeSkeleton: String, letter: String,
    intervalFormats: [String: Any], formatter: PatternFormatter
  ) -> String? {
    let timePatterns = intervalFormats[timeSkeleton] as? [String: String]
    if let pattern = timePatterns?[letter] {
      return pattern
    }
    // Best match skeleton.
    if let (_, bestPatternForField) = bestMatchSkeletonIntervalPattern(
      skeleton: timeSkeleton, letter: letter, intervalFormats: intervalFormats,
      formatter: formatter
    ) {
      return adjustIntervalPatternWidths(
        bestPatternForField, fromKey: timeSkeleton, toSkeleton: timeSkeleton,
        formatter: formatter
      )
    }
    return nil
  }

  /// The full date+time pattern for a time-only skeleton: the locale's yMd best
  /// pattern combined with the skeleton's time pattern via the locale's
  /// dateTimeFormats combining pattern (the "medium" combining, e.g. en
  /// "{1}, {0}"). Returns nil when the locale has no yMd availableFormat or no
  /// combining pattern.
  static func dateDateTimePattern(
    localeData: LocaleDateData, locale: String, timePattern: String,
    formatter: PatternFormatter
  ) -> String? {
    // The locale's yMd best pattern (the date part).
    let yMdPattern = formatter.bestPatternForSkeleton("yMd")
    guard !yMdPattern.isEmpty else {
      return nil
    }
    // The locale's dateTimeFormats combining pattern (short). ICU's date+time
    // interval concatenation uses the SHORT combining pattern (verified: en
    // short "{1}, {0}" → "1/1/1970, 12:00 AM", fr short "{1} {0}" →
    // "01/01/1970 12:00 AM", ja short "{1} {0}" → "1970/1/1 午前0:00").
    guard let dateTimeFormats = localeData.dateTimeFormats,
      let combining = dateTimeFormats["short"] as? String
    else {
      return nil
    }
    // Substitute {1} (the date) with the yMd pattern and {0} (the time) with the
    // time pattern. The CLDR dateTimeFormats convention: {0} is the TIME and {1}
    // is the DATE (e.g. en "{1}, {0}" → "date, time").
    return combining
      .replacingOccurrences(of: "{1}", with: yMdPattern)
      .replacingOccurrences(of: "{0}", with: timePattern)
  }

  /// Whether a skeleton already carries the given pattern letter (as a field,
  /// not inside a quoted literal). Used to guard ICU's genIntervalPattern
  /// field-letter prepend: the prepend only fires when the skeleton does NOT
  /// already have the differing field (ar GyMMM with a month difference must not
  /// prepend "M").
  static func skeletonContains(skeleton: String, letter: String) -> Bool {
    var inQuote = false
    for ch in skeleton {
      if ch == "'" {
        inQuote.toggle()
      } else if !inQuote, ch == letter.first! {
        return true
      }
    }
    return false
  }

  /// The best match skeleton's interval pattern for a greatest-difference field,
  /// following ICU's `genIntervalPattern` best-match-skeleton lookup. When the
  /// skeleton has no intervalFormats of its own, ICU finds the intervalFormats
  /// key whose field CLASSES equal the skeleton's (closest widths, smallest key
  /// on ties) and uses its interval pattern. Returns the best match key and its
  /// interval pattern for the field, or nil when no intervalFormats key matches.
  static func bestMatchSkeletonIntervalPattern(
    skeleton: String, letter: String, intervalFormats: [String: Any],
    formatter: PatternFormatter
  ) -> (String, String)? {
    // The skeleton's field classes (via the PatternFormatter's matcher).
    let skeletonFields = PatternFormatter.SkeletonSkeletonFields(
      skeleton, prefers24Hour: formatter.prefers24Hour
    )
    var bestKey: String?
    var bestPattern: String?
    var bestKeyFields: PatternFormatter.SkeletonSkeletonFields?
    var bestDistance = Int.max
    for (key, value) in intervalFormats {
      // Skip the meta keys (intervalFormatFallback, intervalFormatRanges).
      guard key != "intervalFormatFallback", key != "intervalFormatRanges" else { continue }
      guard let patterns = value as? [String: String], let pattern = patterns[letter] else { continue }
      let keyFields = PatternFormatter.SkeletonSkeletonFields(
        key, prefers24Hour: formatter.prefers24Hour
      )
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
    guard let bk = bestKey, let bp = bestPattern else { return nil }
    return (bk, bp)
  }

  /// Adjust a best match skeleton's interval pattern's field widths to the
  /// target skeleton's widths, following ICU's `adjustFieldWidth`. ICU only
  /// INSERTS letters, and only when the pattern's run of a letter EQUALS the
  /// best match skeleton's field count for that class (`fieldCount == count`)
  /// AND the target skeleton's count is larger: it appends
  /// `targetWidth - skeletonWidth` more of the letter (en yMMMd "d–d MMM y"
  /// month run 3 == skeleton month width 3 → insert 1 → "d–d MMMM y"). It NEVER
  /// replaces a run, and it does NOT fire when the pattern's run differs from
  /// the skeleton's width — so cs yMMMd "d.–d. M. y" (month run 1) under the
  /// yMMMd skeleton (month width 3) does NOT insert, and the cs yMMMMd month
  /// stays the numeric "1." (ICU "1.–2. 1. 1970"), not the widened name
  /// "ledna". Verified (ICU4C 79.1).
  static func adjustIntervalPatternWidths(
    _ pattern: String, fromKey: String, toSkeleton: String,
    formatter: PatternFormatter
  ) -> String {
    let bestFields = PatternFormatter.SkeletonSkeletonFields(
      fromKey, prefers24Hour: formatter.prefers24Hour
    )
    let targetFields = PatternFormatter.SkeletonSkeletonFields(
      toSkeleton, prefers24Hour: formatter.prefers24Hour
    )
    // The number of letters to INSERT after each letter's run, keyed on the
    // letter: the target's width minus the best match skeleton's width, but ONLY
    // when the pattern's run of that letter equals the best match skeleton's
    // width (ICU's `fieldCount == count` guard). Computed per run below.
    var out = ""
    var inQuote = false
    var i = pattern.startIndex
    while i < pattern.endIndex {
      let ch = pattern[i]
      if ch == "'" {
        let next = pattern.index(after: i)
        if next < pattern.endIndex && pattern[next] == "'" {
          out += "''"
          i = pattern.index(after: next)
        } else {
          inQuote.toggle()
          out.append(ch)
          i = next
        }
      } else if !inQuote, ch.isLetter {
        // Count the run of this letter.
        var runEnd = i
        var runCount = 0
        while runEnd < pattern.endIndex && pattern[runEnd] == ch {
          runCount += 1
          runEnd = pattern.index(after: runEnd)
        }
        out += String(repeating: ch, count: runCount)
        // Insert only when the run equals the best match skeleton's width for
        // this letter's field class AND the target is wider (ICU's
        // `fieldCount == count && inputFieldCount > fieldCount`).
        if let field = dateField(for: ch),
          let bestWidth = bestFields.widths[field],
          runCount == bestWidth,
          let targetWidth = targetFields.widths[field],
          targetWidth > bestWidth
        {
          out += String(repeating: ch, count: targetWidth - bestWidth)
        }
        i = runEnd
      } else {
        out.append(ch)
        i = pattern.index(after: i)
      }
    }
    return out
  }

  /// The `DateField` for a pattern letter (the interval patterns use the LDML
  /// pattern letters M/d/y/…).
  static func dateField(for ch: Character) -> DateField? {
    DateField(rawValue: String(ch))
  }

  /// Whether the greatest-difference `field` is finer (smaller) than every
  /// field in `pattern`, following ICU's `SimpleDateFormat.isFieldUnitIgnored`.
  /// The field levels (ICU's PATTERN_CHAR_TO_LEVEL / CALENDAR_FIELD_TO_LEVEL):
  /// G=0, y=10, M=20, d=30, a=40, h=50, m=60, s=70. The field is ignored when
  /// its level is greater than the maximum level in the pattern (the pattern
  /// covers only coarser fields).
  static func isFieldUnitIgnored(_ pattern: String, field: IntervalField) -> Bool {
    let fieldLevel: Int
    switch field {
    case .era: fieldLevel = 0
    case .year: fieldLevel = 10
    case .month: fieldLevel = 20
    case .day: fieldLevel = 30
    case .ampm: fieldLevel = 40
    case .hour: fieldLevel = 50
    case .minute: fieldLevel = 60
    case .second: fieldLevel = 70
    }
    // The maximum field level in the pattern.
    var maxLevel = -1
    var inQuote = false
    var i = pattern.startIndex
    while i < pattern.endIndex {
      let ch = pattern[i]
      if ch == "'" {
        let next = pattern.index(after: i)
        if next < pattern.endIndex && pattern[next] == "'" {
          i = pattern.index(after: next)
        } else {
          inQuote.toggle()
        }
      } else if !inQuote, let level = patternCharLevel(ch), level > maxLevel {
        maxLevel = level
      }
      i = pattern.index(after: i)
    }
    return fieldLevel > maxLevel
  }

  /// The ICU field level of a pattern letter (PATTERN_CHAR_TO_LEVEL), or nil
  /// for a non-pattern character. G=0, y=10, M/L=20, d/D/E=30, a=40, h/H/K=50,
  /// m=60, s/S=70/80.
  static func patternCharLevel(_ ch: Character) -> Int? {
    switch ch {
    case "G": return 0
    case "y", "u": return 10
    case "M", "L", "Q": return 20
    case "d", "D", "E", "c": return 30
    case "a", "b": return 40
    case "h", "H", "K", "k": return 50
    case "m": return 60
    case "s": return 70
    case "S": return 80
    default: return nil
    }
  }

  /// Apply the fallback pattern "{0} – {1}" (or the locale's variant) by
  /// substituting {0} with the first date and {1} with the second. Quoted
  /// literals pass through; other text passes through.
  private func applyFallback(_ fallback: String, first: String, second: String) -> String {
    var out = ""
    var i = fallback.startIndex
    while i < fallback.endIndex {
      let c = fallback[i]
      if c == "{" {
        if let close = fallback[fallback.index(after: i)...].firstIndex(of: "}") {
          let inner = String(fallback[fallback.index(after: i)..<close])
          if inner == "0" {
            out += first
          } else if inner == "1" {
            out += second
          } else {
            out += inner
          }
          i = fallback.index(after: close)
        } else {
          out.append(c)
          i = fallback.index(after: i)
        }
      } else if c == "'" {
        // A quoted literal: consume until the closing quote, collapsing '' to '.
        var j = fallback.index(after: i)
        var literal = ""
        while j < fallback.endIndex {
          if fallback[j] == "'" {
            let next = fallback.index(after: j)
            if next < fallback.endIndex && fallback[next] == "'" {
              literal += "'"
              j = fallback.index(after: next)
            } else {
              j = next
              break
            }
          } else {
            literal.append(fallback[j])
            j = fallback.index(after: j)
          }
        }
        out += literal
        i = j
      } else {
        out.append(c)
        i = fallback.index(after: i)
      }
    }
    return out
  }

  /// Split an interval pattern into its first and second part at the first
  /// repeated pattern letter, following ICU's `DateIntervalInfo.splitPatternInto2Part`.
  /// Returns the character index where the second part begins. The algorithm
  /// tracks runs of pattern letters (outside quotes); when a letter's run ends
  /// and that letter has been seen before, the run is the "second part" and the
  /// split point is the start of that run.
  static func splitPatternInto2Part(_ pattern: String) -> Int {
    let chars = Array(pattern)
    var inQuote = false
    var prevCh: Character = "\0"
    var count = 0
    // patternRepeated: whether a pattern letter has been seen (0 = no, 1 = yes).
    var patternRepeated: [Character: Int] = [:]
    var foundRepetition = false
    var i = 0
    while i < chars.count {
      let ch = chars[i]
      if ch != prevCh && count > 0 {
        // Check the repeativeness of the previous pattern letter.
        let repeated = patternRepeated[prevCh] ?? 0
        if repeated == 0 {
          patternRepeated[prevCh] = 1
        } else {
          foundRepetition = true
          break
        }
        count = 0
      }
      if ch == "'" {
        // Consecutive single quotes are a single quote literal.
        if i + 1 < chars.count && chars[i + 1] == "'" {
          i += 1
        } else {
          inQuote.toggle()
        }
      } else if !inQuote && ch.isLetter {
        prevCh = ch
        count += 1
      }
      i += 1
    }
    // Check the last pattern char: "dd MM" (no repetition), "d-d" (last char
    // repeated), "d-d MM" (repetition found).
    if count > 0 && !foundRepetition {
      if (patternRepeated[prevCh] ?? 0) == 0 {
        count = 0
      }
    }
    // The split point is `i - count` (the start of the last run).
    return i - count
  }
}

/// The greatest-difference calendar field for an interval, in ICU's order.
enum IntervalField {
  case era
  case year
  case month
  case day
  case ampm
  case hour
  case minute
  case second
}