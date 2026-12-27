// SmokeTests.swift — Tests/DateFormatTests
import XCTest
@testable import DateFormat

final class SmokeTests: XCTestCase {
  func testVersion() {
    XCTAssertFalse(DateFormatVersion.version.isEmpty)
  }
}
