// CalendarFieldsTests.swift — Tests/DateFormatTests
//
// ROADMAP M1: the Gregorian calendar field extraction from an instant and a
// zone offset. Every field is checked against a known date.

import XCTest
@testable import DateFormat

final class CalendarFieldsTests: XCTestCase {
  // 1970-01-01 00:00:00 UTC was a Thursday.
  func testEpoch() {
    let f = CalendarMath.fields(utcSeconds: 0, offsetSeconds: 0)
    XCTAssertEqual(f.year, 1970)
    XCTAssertEqual(f.month, 1)
    XCTAssertEqual(f.day, 1)
    XCTAssertEqual(f.era, 1) // CE
    XCTAssertEqual(f.yearOfEra, 1970)
    // Thursday, with the default firstDayOfWeek=1 (Monday): Mon=0, Tue=1,
    // Wed=2, Thu=3.
    XCTAssertEqual(f.dayOfWeek, 3)
    XCTAssertEqual(f.hour, 0)
    XCTAssertEqual(f.minute, 0)
    XCTAssertEqual(f.second, 0)
  }

  // 2000-02-29 (leap day).
  func testLeapDay() {
    // 2000-02-29 12:00:00 UTC = 951825600
    let f = CalendarMath.fields(utcSeconds: 951825600, offsetSeconds: 0)
    XCTAssertEqual(f.year, 2000)
    XCTAssertEqual(f.month, 2)
    XCTAssertEqual(f.day, 29)
    XCTAssertEqual(f.dayOfYear, 60) // Jan 31 + Feb 29 = 60
    XCTAssertTrue(CalendarMath.isLeapYear(2000))
    XCTAssertFalse(CalendarMath.isLeapYear(1900))
    XCTAssertTrue(CalendarMath.isLeapYear(2000))
  }

  // A year boundary: 2024-12-31 23:59:59 UTC.
  func testYearBoundary() {
    // 2024-12-31 23:59:59 UTC = 1735689599
    let f = CalendarMath.fields(utcSeconds: 1735689599, offsetSeconds: 0)
    XCTAssertEqual(f.year, 2024)
    XCTAssertEqual(f.month, 12)
    XCTAssertEqual(f.day, 31)
    XCTAssertEqual(f.hour, 23)
    XCTAssertEqual(f.minute, 59)
    XCTAssertEqual(f.second, 59)
    XCTAssertEqual(f.dayOfYear, 366) // 2024 is a leap year
  }

  // A BCE date: 1 BCE (astronomical year 0).
  func testBCE() {
    // 0000-01-01 (astronomical year 0 = 1 BCE) — compute its epoch days.
    let days = CalendarMath.daysFromCivil(year: 0, month: 1, day: 1)
    let f = CalendarMath.fields(utcSeconds: days * 86400, offsetSeconds: 0)
    XCTAssertEqual(f.year, 0)
    XCTAssertEqual(f.era, 0) // BCE
    XCTAssertEqual(f.yearOfEra, 1) // 1 BCE
    XCTAssertEqual(f.month, 1)
    XCTAssertEqual(f.day, 1)
  }

  // The quarter and month.
  func testQuarter() {
    let f = CalendarMath.fields(utcSeconds: 0, offsetSeconds: 0)
    XCTAssertEqual(f.quarter, 1) // January
    // 2024-07-15 = quarter 3
    let jul = CalendarMath.daysFromCivil(year: 2024, month: 7, day: 15)
    let f2 = CalendarMath.fields(utcSeconds: jul * 86400, offsetSeconds: 0)
    XCTAssertEqual(f2.quarter, 3)
  }

  // The cyclic year (sexagenary), anchored at year 1 CE = 0.
  func testCyclicYear() {
    let f = CalendarMath.fields(utcSeconds: 0, offsetSeconds: 0)
    // 1970: (1970 - 1) % 60 = 1969 % 60 = 49
    XCTAssertEqual(f.cyclicYear, 49)
  }

  // The day of year.
  func testDayOfYear() {
    XCTAssertEqual(CalendarMath.dayOfYear(year: 2024, month: 1, day: 1), 1)
    XCTAssertEqual(CalendarMath.dayOfYear(year: 2024, month: 2, day: 1), 32)
    XCTAssertEqual(CalendarMath.dayOfYear(year: 2024, month: 3, day: 1), 61) // 2024 leap
    XCTAssertEqual(CalendarMath.dayOfYear(year: 2023, month: 3, day: 1), 60) // 2023 non-leap
  }

  // The offset shifts the local date.
  func testOffsetShiftsDate() {
    // 2024-01-01 00:00:00 UTC is 2023-12-31 19:00 in America/New_York (UTC-5).
    let jan1 = CalendarMath.daysFromCivil(year: 2024, month: 1, day: 1) * 86400
    let f = CalendarMath.fields(utcSeconds: jan1, offsetSeconds: -5 * 3600)
    XCTAssertEqual(f.year, 2023)
    XCTAssertEqual(f.month, 12)
    XCTAssertEqual(f.day, 31)
    XCTAssertEqual(f.hour, 19)
  }

  // daysFromCivil / civilFromDays are inverses.
  func testRoundTrip() {
    for (y, m, d) in [(1970, 1, 1), (2000, 2, 29), (2024, 12, 31), (0, 1, 1), (-1, 6, 15), (9999, 12, 31)] {
      let days = CalendarMath.daysFromCivil(year: y, month: m, day: d)
      let (y2, m2, d2) = CalendarMath.civilFromDays(days)
      XCTAssertEqual(y2, y, "round trip year failed for \(y)-\(m)-\(d)")
      XCTAssertEqual(m2, m, "round trip month failed for \(y)-\(m)-\(d)")
      XCTAssertEqual(d2, d, "round trip day failed for \(y)-\(m)-\(d)")
    }
  }
}