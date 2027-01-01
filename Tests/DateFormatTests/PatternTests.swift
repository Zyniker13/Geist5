// PatternTests.swift — Tests/DateFormatTests
//
// ROADMAP M1: pattern parsing with quoted literals, and every field letter's
// widths. Each test is named for the section of LDML Part 4 it covers.

import XCTest
@testable import DateFormat

final class PatternTests: XCTestCase {
  // MARK: - Pattern parsing (LDML Part 4, "Pattern Syntax")

  func testParseQuotedLiteral() {
    let items = try! PatternParser.parse("'today is' yyyy")
    XCTAssertEqual(items.count, 2)
    // The quoted literal is "today is" plus the space after the closing quote
    // (the space is an unquoted literal character).
    if case .literal(let text) = items[0] { XCTAssertEqual(text, "today is ") }
    else { XCTFail("expected a literal") }
    if case .field(.year, let width) = items[1] { XCTAssertEqual(width, 4) }
    else { XCTFail("expected a year field") }
  }

  func testParseEscapedApostrophe() {
    // '' inside a quoted literal is an escaped apostrophe.
    let items = try! PatternParser.parse("'it''s'")
    XCTAssertEqual(items.count, 1)
    if case .literal(let text) = items[0] { XCTAssertEqual(text, "it's") }
    else { XCTFail("expected a literal") }
  }

  func testParseFieldWidths() {
    // A run of the same letter is one item whose width is the run length.
    let items = try! PatternParser.parse("MMMM")
    if case .field(.month, let width) = items[0] { XCTAssertEqual(width, 4) }
    else { XCTFail("expected a month field") }
    let items2 = try! PatternParser.parse("MM")
    if case .field(.month, let width) = items2[0] { XCTAssertEqual(width, 2) }
    else { XCTFail("expected a month field") }
  }

  // MARK: - Field letters (LDML Part 4, "Date/Time Format Symbols")

  private func format(_ pattern: String, year: Int, month: Int, day: Int, hour: Int = 0, minute: Int = 0, second: Int = 0) -> String {
    let fmt = DateFormat(locale: "en", timeZone: "Etc/UTC")
    return fmt.format(year: year, month: month, day: day, hour: hour, minute: minute, second: second, pattern: pattern) ?? "<nil>"
  }

  func testEraLetter() {
    // G: the era. 2024 is AD; year 0 (1 BCE) is BC.
    XCTAssertEqual(format("G", year: 2024, month: 1, day: 1), "AD")
    XCTAssertEqual(format("G", year: 0, month: 1, day: 1), "BC")
  }

  func testYearLetter() {
    // y: the year, with its widths.
    XCTAssertEqual(format("y", year: 2024, month: 1, day: 1), "2024")
    XCTAssertEqual(format("yy", year: 2024, month: 1, day: 1), "24")
    XCTAssertEqual(format("yyyy", year: 2024, month: 1, day: 1), "2024")
    // A year before 1000 pads to 4 digits.
    XCTAssertEqual(format("yyyy", year: 45, month: 1, day: 1), "0045")
  }

  func testQuarterLetter() {
    // Q: the quarter. Width 1–2: the number (padded); 3: the abbreviated
    // name ("Q1"); 4: the wide name; 5: the narrow name.
    XCTAssertEqual(format("Q", year: 2024, month: 1, day: 1), "1")
    XCTAssertEqual(format("QQ", year: 2024, month: 1, day: 1), "01")
    XCTAssertEqual(format("QQQ", year: 2024, month: 1, day: 1), "Q1")
    XCTAssertEqual(format("QQQ", year: 2024, month: 7, day: 1), "Q3")
    XCTAssertEqual(format("QQQQ", year: 2024, month: 1, day: 1), "1st quarter")
  }

  func testMonthLetter() {
    // M: the month, with its widths.
    XCTAssertEqual(format("M", year: 2024, month: 3, day: 1), "3")
    XCTAssertEqual(format("MM", year: 2024, month: 3, day: 1), "03")
    XCTAssertEqual(format("MMM", year: 2024, month: 3, day: 1), "Mar")
    XCTAssertEqual(format("MMMM", year: 2024, month: 3, day: 1), "March")
  }

  func testDayOfMonthLetter() {
    // d: the day of the month.
    XCTAssertEqual(format("d", year: 2024, month: 1, day: 5), "5")
    XCTAssertEqual(format("dd", year: 2024, month: 1, day: 5), "05")
  }

  func testDayOfWeekLetter() {
    // E: the day of the week. 2024-01-01 was a Monday.
    // E gives names at every width: abbreviated at 1–3, wide at 4, narrow at 5.
    // The default firstDayOfWeek=1 (Monday), so Monday is index 0 (absolute).
    XCTAssertEqual(format("E", year: 2024, month: 1, day: 1), "Mon")
    // Width 5 is the narrow name; Monday's narrow name is "M".
    XCTAssertEqual(format("EEEEE", year: 2024, month: 1, day: 1), "M")
  }

  func testDayOfYearLetter() {
    // D: the day of the year. 2024-03-01 is day 61 (2024 is a leap year).
    XCTAssertEqual(format("D", year: 2024, month: 3, day: 1), "61")
  }

  func testHourLetters() {
    // h: 1–12; H: 0–23; K: 0–11; k: 1–24. Width 1: at least 1 digit; width
    // 2+: padded to 2.
    XCTAssertEqual(format("h", year: 2024, month: 1, day: 1, hour: 0), "12")
    XCTAssertEqual(format("h", year: 2024, month: 1, day: 1, hour: 13), "1")
    XCTAssertEqual(format("H", year: 2024, month: 1, day: 1, hour: 0), "0")
    XCTAssertEqual(format("HH", year: 2024, month: 1, day: 1, hour: 0), "00")
    XCTAssertEqual(format("H", year: 2024, month: 1, day: 1, hour: 13), "13")
    XCTAssertEqual(format("K", year: 2024, month: 1, day: 1, hour: 13), "1")
    XCTAssertEqual(format("k", year: 2024, month: 1, day: 1, hour: 0), "24")
  }

  func testMinuteAndSecondLetters() {
    // m: minute; s: second; S: fractional seconds. Width 1: at least 1 digit;
    // width 2+: padded to 2.
    XCTAssertEqual(format("m", year: 2024, month: 1, day: 1, minute: 5), "5")
    XCTAssertEqual(format("mm", year: 2024, month: 1, day: 1, minute: 5), "05")
    XCTAssertEqual(format("s", year: 2024, month: 1, day: 1, second: 7), "7")
    XCTAssertEqual(format("ss", year: 2024, month: 1, day: 1, second: 7), "07")
    XCTAssertEqual(format("SSS", year: 2024, month: 1, day: 1), "000")
  }

  func testDayPeriodLetter() {
    // a: am/pm.
    XCTAssertEqual(format("a", year: 2024, month: 1, day: 1, hour: 9), "AM")
    XCTAssertEqual(format("a", year: 2024, month: 1, day: 1, hour: 15), "PM")
  }

  func testFullPattern() {
    // A full pattern combining fields and literals.
    let result = format("yyyy-MM-dd HH:mm", year: 2024, month: 3, day: 15, hour: 14, minute: 30)
    XCTAssertEqual(result, "2024-03-15 14:30")
  }
}