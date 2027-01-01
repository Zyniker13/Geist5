// CalendarFields.swift — Sources/DateFormat
//
// Gregorian calendar fields from an instant (seconds and nanoseconds since
// 1970 UTC) and a time zone offset (ROADMAP M1). The proleptic Gregorian
// calendar is well-defined, so the field extraction is pure date arithmetic —
// no Foundation Calendar (which differs between platforms).
//
// The instant is converted to a local calendar date by adding the zone's
// offset to the UTC instant; the offset itself comes from swift-tz (M3 wires
// it up; M1 takes the offset as a parameter so the field math is testable
// without a time zone database).

/// The proleptic Gregorian calendar fields of a local instant.
struct CalendarFields {
  /// The era: 0 for BCE, 1 for CE (the Gregorian calendar's eras).
  var era: Int = 0
  /// The full year (extended: can be negative for BCE, large for CE).
  var year: Int = 0
  /// The year within the era (1-based; 1 for year 1 CE, 1 for year 1 BCE).
  var yearOfEra: Int = 0
  /// The cyclic year (the year mod 60, in the sexagenary cycle), 0-based.
  var cyclicYear: Int = 0
  /// The quarter within the year, 1-based (1–4).
  var quarter: Int = 0
  /// The month within the year, 1-based (1–12).
  var month: Int = 0
  /// The week of the year within the year, 1-based. Computed with the locale's
  /// first day of the week and minimal days (set by the caller).
  var weekOfYear: Int = 0
  /// The week of the month within the month, 1-based. Computed with the
  /// locale's first day of the week and minimal days.
  var weekOfMonth: Int = 0
  /// The day of the month, 1-based.
  var day: Int = 0
  /// The day of the year, 1-based.
  var dayOfYear: Int = 0
  /// The day of the week, 0-based from the locale's first day (0 = first day).
  var dayOfWeek: Int = 0
  /// The absolute day of the week (0 = Sunday … 6 = Saturday), for name
  /// lookups that are indexed by the absolute weekday.
  var dayOfWeekAbsolute: Int = 0
  /// The day period: 0 = am, 1 = pm (for the hour cycle).
  var dayPeriod: Int = 0
  /// The hour in the day cycle (0–23), h11 (1–12), h12 (1–12), H (0–23),
  /// K (0–11), k (1–24). Filled by the formatter per the pattern letter.
  var hour: Int = 0
  /// The minute (0–59).
  var minute: Int = 0
  /// The second (0–59).
  var second: Int = 0
  /// The fractional seconds, as nanoseconds (0–999999999).
  var nanosecond: Int = 0
}

/// Convert a UTC instant (seconds since 1970) to proleptic Gregorian calendar
/// fields for a local instant at the given offset (seconds east of UTC).
///
/// The algorithm is the well-known civil-from-days conversion (Howard Hinnant's
/// days_from_civil / civil_from_days), which is exact for the proleptic
/// Gregorian calendar over the full range the fixtures use.
enum CalendarMath {
  /// The number of days since the epoch (1970-01-01) for a proleptic Gregorian
  /// date (year, month 1-based, day 1-based). Inverse of `civilFromDays`.
  /// This is Howard Hinnant's days_from_civil algorithm, verbatim.
  static func daysFromCivil(year: Int, month: Int, day: Int) -> Int {
    // y from the algorithm's perspective: the year whose March-based year this
    // is. January and February (month 1, 2) belong to the previous year in the
    // March-shifted system.
    var y = year
    if month <= 2 { y -= 1 }
    let era = (y >= 0 ? y : y - 399) / 400
    let yoe = y - era * 400 // [0, 399]
    // m in the algorithm is 0-based with March = 0. month is 1-based with
    // January = 1, so March = 3 → m = month - 3 + 12*... Use the canonical
    // mapping: m = (month + 9) % 12 gives March=0, April=1, …, February=11.
    let m = (month + 9) % 12
    let doy = (153 * m + 2) / 5 + day - 1 // [0, 365]
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy // [0, 146096]
    return era * 146097 + doe - 719468
  }

  /// The proleptic Gregorian (year, month, day) for a number of days since the
  /// epoch. Inverse of `daysFromCivil`.
  static func civilFromDays(_ z: Int) -> (year: Int, month: Int, day: Int) {
    let z = z + 719468
    let era = (z >= 0 ? z : z - 146096) / 146097
    let doe = z - era * 146097 // [0, 146096]
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365 // [0, 399]
    let y = yoe + era * 400
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100) // [0, 365]
    let mp = (5 * doy + 2) / 153 // [0, 11]
    let day = doy - (153 * mp + 2) / 5 + 1 // [1, 31]
    let month = mp + (mp < 10 ? 3 : -9) // [1, 12]
    return (y + (month <= 2 ? 1 : 0), month, day)
  }

  /// Whether a proleptic Gregorian year is a leap year.
  static func isLeapYear(_ year: Int) -> Bool {
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
  }

  /// The number of days in a proleptic Gregorian month.
  static func daysInMonth(year: Int, month: Int) -> Int {
    switch month {
    case 1, 3, 5, 7, 8, 10, 12: return 31
    case 4, 6, 9, 11: return 30
    case 2: return isLeapYear(year) ? 29 : 28
    default: return 0
    }
  }

  /// Extract the calendar fields for a local instant. `utcSeconds` is the
  /// seconds since 1970 UTC; `offsetSeconds` is the zone's offset east of UTC.
  /// `firstDayOfWeek` (0 = Sunday … 6 = Saturday) and `minimalDays` (the
  /// minimal days in the first week, 1–7) drive the week-of-year and
  /// week-of-month computation (the locale's values, CLDR "firstDay" and
  /// "minimalDays").
  static func fields(utcSeconds: Int, offsetSeconds: Int, firstDayOfWeek: Int = 1, minimalDays: Int = 1) -> CalendarFields {
    let localSeconds = utcSeconds + offsetSeconds
    let days = floorDiv(localSeconds, 86400)
    let secondsOfDay = localSeconds - days * 86400
    let (year, month, day) = civilFromDays(days)

    var f = CalendarFields()
    _ = f // silence the "never mutated" warning until the fields are filled
    // Era and year-of-era: year 0 is 1 BCE in the astronomical count; the
    // Gregorian eras are BCE (era 0) and CE (era 1). Year 1 CE is era 1,
    // year-of-era 1. Year 1 BCE (astronomical year 0) is era 0, year-of-era 1.
    if year >= 1 {
      f.era = 1
      f.year = year
      f.yearOfEra = year
    } else {
      f.era = 0
      f.year = year
      // Astronomical year 0 is 1 BCE; year -1 is 2 BCE; etc.
      f.yearOfEra = 1 - year
    }
    // The cyclic year (sexagenary cycle), 0-based, anchored at year 1 CE = 0.
    f.cyclicYear = ((year - 1) % 60 + 60) % 60
    f.quarter = (month - 1) / 3 + 1
    f.month = month
    f.day = day

    // Day of year.
    f.dayOfYear = dayOfYear(year: year, month: month, day: day)

    // Day of week: 1970-01-01 was a Thursday. With Sunday=0, Thursday is 4,
    // so the absolute weekday is (daysSinceEpoch + 4) mod 7.
    let weekdayAbsolute = ((days + 4) % 7 + 7) % 7 // 0 = Sunday
    f.dayOfWeek = (weekdayAbsolute - firstDayOfWeek + 7) % 7
    f.dayOfWeekAbsolute = weekdayAbsolute

    // Week of year and week of month, using the locale's first day and minimal
    // days. The week-of-year algorithm: the first week of the year is the one
    // containing at least `minimalDays` days of the new year (or, equivalently,
    // the week whose first day is on or before the first day that has
    // `minimalDays` days remaining in the year).
    f.weekOfYear = weekOfYear(year: year, month: month, day: day, days: days, firstDayOfWeek: firstDayOfWeek, minimalDays: minimalDays)
    f.weekOfMonth = weekOfMonth(year: year, month: month, day: day, firstDayOfWeek: firstDayOfWeek, minimalDays: minimalDays)

    // Time of day.
    f.hour = secondsOfDay / 3600
    f.minute = (secondsOfDay % 3600) / 60
    f.second = secondsOfDay % 60
    f.nanosecond = 0
    // Day period: am (0) for hours 0–11, pm (1) for 12–23.
    f.dayPeriod = f.hour < 12 ? 0 : 1
    return f
  }

  /// The day of the year (1-based) for a date.
  static func dayOfYear(year: Int, month: Int, day: Int) -> Int {
    var total = day
    for m in 1..<month {
      total += daysInMonth(year: year, month: m)
    }
    return total
  }

  /// Floor division (the result rounds toward negative infinity).
  static func floorDiv(_ a: Int, _ b: Int) -> Int {
    let q = a / b
    let r = a % b
    return (r != 0 && ((r < 0) != (b < 0))) ? q - 1 : q
  }

  /// The week of the year (1-based), using the locale's first day of the week
  /// and the minimal days in the first week.
  ///
  /// The week belongs to the LATEST year that contains at least `minimalDays`
  /// of the week's days (ICU's rule, reverse-engineered from the fixtures). The
  /// week number is the week's position within that year, where the first week
  /// of a year is the week containing January 1 if it has at least
  /// `minimalDays` days in the year, else the first week starts a week later.
  static func weekOfYear(year: Int, month: Int, day: Int, days: Int, firstDayOfWeek: Int, minimalDays: Int) -> Int {
    // The week containing the date: its start is `days` minus the offset of the
    // date's weekday from the locale's first day.
    let dateWeekday = ((days + 4) % 7 + 7) % 7 // 0 = Sunday
    let weekStart = days - ((dateWeekday - firstDayOfWeek + 7) % 7)
    // The week's last day.
    let weekEnd = weekStart + 6

    // The number of the week's days that fall in a given year.
    func daysInYear(_ y: Int) -> Int {
      let yearStart = daysFromCivil(year: y, month: 1, day: 1)
      let yearEnd = daysFromCivil(year: y, month: 12, day: 31)
      let lo = max(weekStart, yearStart)
      let hi = min(weekEnd, yearEnd)
      return hi >= lo ? hi - lo + 1 : 0
    }

    // Ownership: the LATEST year with at least `minimalDays` days in the week.
    var owner: Int?
    if daysInYear(year + 1) >= minimalDays {
      owner = year + 1
    } else if daysInYear(year) >= minimalDays {
      owner = year
    } else if daysInYear(year - 1) >= minimalDays {
      owner = year - 1
    }
    if owner == nil {
      // Fallback: the year of the date itself.
      owner = year
    }
    let ownerYear = owner!

    // The first week of the owner year.
    let jan1Days = daysFromCivil(year: ownerYear, month: 1, day: 1)
    let jan1Weekday = ((jan1Days + 4) % 7 + 7) % 7
    let firstWeekday = (jan1Weekday - firstDayOfWeek + 7) % 7
    var firstWeekStart = jan1Days - firstWeekday
    // If the week containing January 1 has fewer than `minimalDays` days in the
    // owner year, the first week starts a week later.
    let jan1WeekEnd = firstWeekStart + 6
    let ownerYearEnd = daysFromCivil(year: ownerYear, month: 12, day: 31)
    let lo = max(firstWeekStart, jan1Days)
    let hi = min(jan1WeekEnd, ownerYearEnd)
    let daysInFirstWeek = hi >= lo ? hi - lo + 1 : 0
    if daysInFirstWeek < minimalDays {
      firstWeekStart += 7
    }

    var week = (weekStart - firstWeekStart) / 7 + 1
    if week < 1 {
      // The week is before the owner year's first week, so it belongs to the
      // previous year's last week.
      let prevYear = ownerYear - 1
      let prevJan1Days = daysFromCivil(year: prevYear, month: 1, day: 1)
      let prevJan1Weekday = ((prevJan1Days + 4) % 7 + 7) % 7
      let prevFirstWeekday = (prevJan1Weekday - firstDayOfWeek + 7) % 7
      var prevFirstWeekStart = prevJan1Days - prevFirstWeekday
      let prevJan1WeekEnd = prevFirstWeekStart + 6
      let prevYearEnd = daysFromCivil(year: prevYear, month: 12, day: 31)
      let plo = max(prevFirstWeekStart, prevJan1Days)
      let phi = min(prevJan1WeekEnd, prevYearEnd)
      let prevDaysInFirstWeek = phi >= plo ? phi - plo + 1 : 0
      if prevDaysInFirstWeek < minimalDays {
        prevFirstWeekStart += 7
      }
      week = (weekStart - prevFirstWeekStart) / 7 + 1
    }
    return week
  }

  /// The week of the month (the `W` field), following ICU's Calendar::weekNumber:
  /// the period (month) starts on day 1, whose weekday is `firstDayOfPeriodWeekday`
  /// (0 = Sunday … 6 = Saturday, the same numbering as `firstDayOfWeek`). The week
  /// number is `(day + periodStartDayOfWeek - 1) / 7`, incremented by one when the
  /// first week is at least `minimalDays` days long.
  static func weekOfMonth(year: Int, month: Int, day: Int, firstDayOfWeek: Int, minimalDays: Int) -> Int {
    let firstDays = daysFromCivil(year: year, month: month, day: 1)
    // The weekday of the 1st of the month, 0 = Sunday … 6 = Saturday.
    let firstDayOfPeriodWeekday = ((firstDays + 4) % 7 + 7) % 7
    // ICU: periodStartDayOfWeek = (dayOfWeek - firstDayOfWeek - dayOfPeriod + 1) % 7,
    // where dayOfWeek is the 1st's weekday and dayOfPeriod is 1. In the 0=Sunday
    // numbering this is (firstDayOfPeriodWeekday - firstDayOfWeek) mod 7.
    var periodStartDayOfWeek = (firstDayOfPeriodWeekday - firstDayOfWeek) % 7
    if periodStartDayOfWeek < 0 { periodStartDayOfWeek += 7 }
    var weekNo = (day + periodStartDayOfWeek - 1) / 7
    if (7 - periodStartDayOfWeek) >= minimalDays { weekNo += 1 }
    return weekNo
  }
}