// DateFormat.swift — Sources/DateFormat
//
// swift-date-format: the public API. Formats an instant (seconds and
// nanoseconds since 1970 UTC, or a year/month/day/time) with a time zone name,
// for a locale, from the CLDR data. No Foundation DateFormatter, Calendar,
// TimeZone, or Locale in the library.

/// The library's version.
public enum DateFormatVersion {
  public static let version = "0.1.0"
}

/// Formats dates and times for a locale, from an instant and a time zone.
public struct DateFormat {
  /// The locale's tag (e.g. "en", "de", "ar").
  public let locale: String
  /// The time zone name (e.g. "Etc/UTC", "America/New_York").
  public let timeZone: String
  /// The locale's date data (months, days, eras), read from the generated
  /// tables. M1 uses the English fallback; M2 reads the locale's CLDR data.
  let dateData: LocaleDateData

  /// Creates a formatter for a locale and time zone.
  public init(locale: String, timeZone: String) {
    self.locale = locale
    self.timeZone = timeZone
    // M1: the English date data until the locale tables are wired (M2).
    self.dateData = .english
  }

  /// Format an instant (seconds since 1970 UTC) with a pattern.
  ///
  /// - Parameters:
  ///   - instant: the seconds since 1970 UTC.
  ///   - pattern: an LDML pattern (e.g. "yyyy-MM-dd", "EEEE, MMMM d, y").
  ///   - offsetSeconds: the time zone's offset east of UTC. M1 takes the
  ///     offset as a parameter (swift-tz wires the real lookup in M3); the
  ///     default is UTC.
  /// - Returns: the formatted string, or nil if the pattern is invalid.
  public func format(instant: Int, pattern: String, offsetSeconds: Int = 0) -> String? {
    guard let items = try? PatternParser.parse(pattern) else { return nil }
    let fields = CalendarMath.fields(utcSeconds: instant, offsetSeconds: offsetSeconds)
    let formatter = PatternFormatter(localeData: dateData)
    return formatter.format(fields, items: items)
  }

  /// Format an instant given as a year, month, day, and time, with a pattern.
  public func format(year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0, second: Int = 0, pattern: String) -> String? {
    let days = CalendarMath.daysFromCivil(year: year, month: month, day: day)
    let instant = days * 86400 + hour * 3600 + minute * 60 + second
    return format(instant: instant, pattern: pattern)
  }
}