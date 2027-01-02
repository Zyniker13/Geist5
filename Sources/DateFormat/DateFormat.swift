// DateFormat.swift — Sources/DateFormat
//
// swift-date-format: the public API. Formats an instant (seconds and
// nanoseconds since 1970 UTC, or a year/month/day/time) with a time zone name,
// for a locale, from the CLDR data. No Foundation DateFormatter, Calendar,
// TimeZone, or Locale in the library.

import TZ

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
    // M2: read the locale's date data and week data from the generated tables.
    self.dateData = LocaleDateResolver.dateData(for: locale)
    self.firstDayOfWeek = LocaleDateResolver.weekData(for: locale).firstDay
    self.minimalDays = LocaleDateResolver.weekData(for: locale).minimalDays
  }

  /// The locale's first day of the week (0 = Sunday … 6 = Saturday), from the
  /// territory's CLDR week data.
  let firstDayOfWeek: Int
  /// The minimal days in the first week of the year, from the territory's CLDR
  /// week data.
  let minimalDays: Int

  /// Format an instant (seconds since 1970 UTC) with a pattern.
  ///
  /// - Parameters:
  ///   - instant: the seconds since 1970 UTC.
  ///   - pattern: an LDML pattern (e.g. "yyyy-MM-dd", "EEEE, MMMM d, y").
  ///   - offsetSeconds: the time zone's offset east of UTC. When nil, the
  ///     offset comes from the swift-tz database for the formatter's time
  ///     zone; when set, it overrides the lookup.
  /// - Returns: the formatted string, or nil if the pattern is invalid.
  public func format(instant: Int, pattern: String, offsetSeconds: Int? = nil) -> String? {
    guard let items = try? PatternParser.parse(pattern) else { return nil }
    let offset = offsetSeconds ?? self.offsetSeconds(at: instant)
    let fields = CalendarMath.fields(
      utcSeconds: instant, offsetSeconds: offset,
      firstDayOfWeek: firstDayOfWeek, minimalDays: minimalDays
    )
    let formatter = PatternFormatter(localeData: dateData, locale: locale, firstDayOfWeek: firstDayOfWeek, timeZone: timeZone, instant: instant)
    return formatter.format(fields, items: items)
  }

  /// Format an instant given as a year, month, day, and time, with a pattern.
  public func format(year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0, second: Int = 0, pattern: String) -> String? {
    let days = CalendarMath.daysFromCivil(year: year, month: month, day: day)
    let instant = days * 86400 + hour * 3600 + minute * 60 + second
    return format(instant: instant, pattern: pattern)
  }

  /// Format an instant with a date style and a time style (M2).
  ///
  /// The date and time styles are combined with the locale's date-time format
  /// (or the atTime format when the locale has one). The result is the date
  /// part, the time part, and the separator between them, in the locale's
  /// order.
  public func format(instant: Int, dateStyle: String, timeStyle: String, offsetSeconds: Int? = nil) -> String? {
    let offset = offsetSeconds ?? self.offsetSeconds(at: instant)
    let fields = CalendarMath.fields(
      utcSeconds: instant, offsetSeconds: offset,
      firstDayOfWeek: firstDayOfWeek, minimalDays: minimalDays
    )
    let formatter = PatternFormatter(localeData: dateData, locale: locale, firstDayOfWeek: firstDayOfWeek, timeZone: timeZone, instant: instant)
    return formatter.formatStyle(fields, dateStyle: dateStyle, timeStyle: timeStyle)
  }

  /// Format an instant with a skeleton (M2).
  ///
  /// The skeleton is matched against the locale's availableFormats to find the
  /// best pattern, with field-width adjustment and appendItems applied.
  public func format(instant: Int, skeleton: String, offsetSeconds: Int? = nil) -> String? {
    let offset = offsetSeconds ?? self.offsetSeconds(at: instant)
    let fields = CalendarMath.fields(
      utcSeconds: instant, offsetSeconds: offset,
      firstDayOfWeek: firstDayOfWeek, minimalDays: minimalDays
    )
    let formatter = PatternFormatter(localeData: dateData, locale: locale, firstDayOfWeek: firstDayOfWeek, timeZone: timeZone, instant: instant)
    return formatter.formatSkeleton(fields, skeleton: skeleton)
  }

  /// Format a date/time interval [fromInstant, toInstant] (seconds since 1970
  /// UTC) with a skeleton (M4).
  ///
  /// The greatest calendar field that differs between the two instants selects
  /// the locale's interval pattern (the CLDR `intervalFormats` data); the
  /// pattern is split into its first and second part and each part formatted
  /// with the corresponding date. When the locale has no pattern for that
  /// field, the locale's `intervalFormatFallback` is used with both dates
  /// formatted with the skeleton's best pattern.
  public func format(fromInstant: Int, toInstant: Int, skeleton: String) -> String? {
    let formatter = IntervalFormatter(
      localeData: dateData, locale: locale, firstDayOfWeek: firstDayOfWeek, timeZone: timeZone
    )
    return formatter.format(fromInstant: fromInstant, toInstant: toInstant, skeleton: skeleton)
  }

  /// Format a relative time (`offset` units from now) for the locale (M4).
  ///
  /// - parameters:
  ///   - offset: the amount of units from now (positive future, negative past).
  ///   - unit: the relative unit (year, quarter, month, week, day, hour, minute,
  ///     second).
  ///   - style: the format style (long, short, narrow).
  ///   - numeric: when true, force the numeric form ("in 5 days"); when false,
  ///     use the words form for the -2…2 offsets that have a `relative-type`
  ///     word ("yesterday", "today", "tomorrow") and the numeric form otherwise.
  public func formatRelative(offset: Int, unit: RelativeFormatter.Unit, style: RelativeFormatter.Style = .long, numeric: Bool = false) -> String {
    let formatter = RelativeFormatter(localeData: dateData, locale: locale)
    return formatter.format(offset: offset, unit: unit, style: style, numeric: numeric)
  }

  /// The time zone's offset east of UTC at an instant, from the swift-tz
  /// database. Falls back to 0 (UTC) when the zone is unknown or the database
  /// cannot be loaded.
  public func offsetSeconds(at instant: Int) -> Int {
    guard let zone = TimeZones.database?.zone(named: timeZone) else { return 0 }
    return zone.localTime(at: Int64(instant)).offset
  }
}