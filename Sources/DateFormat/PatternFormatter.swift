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

  /// Format `fields` with the parsed `items`, returning the formatted string.
  func format(_ fields: CalendarFields, items: [PatternItem]) -> String {
    var out = ""
    for item in items {
      switch item {
      case .literal(let text):
        out += text
      case .field(let field, let width):
        out += formatField(field, width: width, fields: fields)
      }
    }
    return out
  }

  /// Format one field with its width.
  private func formatField(_ field: DateField, width: Int, fields: CalendarFields) -> String {
    switch field {
    case .era:
      // G: the era name. Width 1–3: abbreviated; 4: wide; 5: narrow.
      let era = fields.era == 1 ? "AD" : "BC"
      return padOrName(era, width: width, wide: era)
    case .year:
      // y: the year. Width 1: at least 2 digits (no padding beyond); 2: the
      // abbreviated year (last 2 digits); 3–4: the full year padded to 4;
      // 5+: the cyclic year (handled by the formatter's cyclic flag, M2).
      return formatYear(fields.year, width: width)
    case .yearOfWeekBased:
      return formatYear(fields.year, width: width)
    case .quarter:
      // Q: the quarter. Width 1–3: "Qn" or "Quarter n"; 4: the quarter name;
      // 5: the narrow quarter name. M1: numeric.
      return "Q\(fields.quarter)"
    case .month, .standAloneMonth:
      return formatMonth(fields.month, width: width)
    case .weekOfYear:
      return pad(fields.weekOfYear, width: max(width, 1), min: 1)
    case .weekOfMonth:
      return pad(fields.weekOfMonth, width: max(width, 1), min: 1)
    case .dayOfYear:
      return pad(fields.dayOfYear, width: max(width, 1), min: 1)
    case .dayOfMonth:
      return pad(fields.day, width: max(width, 1), min: 1)
    case .dayOfWeek, .dayOfWeekStandalone:
      return formatWeekday(fields.dayOfWeek, width: width, absolute: fields.dayOfWeekAbsolute)
    case .hour12:
      // h: 1–12.
      let h = fields.hour % 12 == 0 ? 12 : fields.hour % 12
      return pad(h, width: max(width, 1), min: 1)
    case .hour24:
      // H: 0–23.
      return pad(fields.hour, width: max(width, 1), min: 2)
    case .hour11:
      // K: 0–11.
      return pad(fields.hour % 12, width: max(width, 1), min: 1)
    case .hour24one:
      // k: 1–24.
      let k = fields.hour == 0 ? 24 : fields.hour
      return pad(k, width: max(width, 1), min: 1)
    case .minute:
      return pad(fields.minute, width: max(width, 1), min: 2)
    case .second:
      return pad(fields.second, width: max(width, 1), min: 2)
    case .fractionalSecond:
      // S: fractional seconds. Width is the number of digits.
      let frac = String(fields.nanosecond).padding(toLength: 9, withPad: "0", startingAt: 0)
      return String(frac.prefix(max(width, 1)))
    case .dayPeriod, .dayPeriodStandAlone:
      // a / b: am/pm.
      return fields.dayPeriod == 0 ? "AM" : "PM"
    case .flexibleDayPeriod:
      // B: flexible day period (midnight, noon, …). M1: numeric-ish fallback.
      return ""
    case .zoneGenericLocation, .zoneSpecific, .localizedGMTOffset,
         .localizedGMTOffsetInline, .zoneExemplarLocation,
         .iso8601Basic, .iso8601Extended:
      // Time zone formats land in M3; M1 emits a placeholder.
      return ""
    }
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

  /// Format a month with its width.
  private func formatMonth(_ month: Int, width: Int) -> String {
    let names = localeData.monthNames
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

  /// Format a weekday with its width. The name lookup uses the absolute
  /// weekday (Sunday=0); the number forms use the index from the locale's
  /// first day.
  private func formatWeekday(_ dayOfWeekFromFirst: Int, width: Int, absolute: Int) -> String {
    let names = localeData.dayNames
    switch width {
    case 1, 2:
      return String(dayOfWeekFromFirst)
    case 3:
      return names.count >= absolute + 1 ? names[absolute].abbreviated : String(dayOfWeekFromFirst)
    case 4:
      return names.count >= absolute + 1 ? names[absolute].wide : String(dayOfWeekFromFirst)
    case 5:
      return names.count >= absolute + 1 ? names[absolute].narrow : String(dayOfWeekFromFirst)
    default:
      return String(dayOfWeekFromFirst)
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
    ]
  )
}