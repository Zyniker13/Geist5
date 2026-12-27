// ConformanceSuiteTests.swift — Tests/ConformanceTests
//
// The conformance harness test: runs every fixture case through the library
// and checks the expected-failures list. At M0 the library formats nothing, so
// every case is an expected failure; the list is generated from the fixtures
// and only ever shrinks.

import XCTest
@testable import DateFormat

final class ConformanceSuiteTests: XCTestCase {
  func testConformanceSuiteRunsAndReports() throws {
    let root = try conformanceRoot()
    let result = ConformanceHarness.runAll(root: root)
    // Report the counts so a human reading the test output sees them.
    print("M0 conformance: \(result.passes)/\(result.total) cases pass")
    // The harness fails only on a harness error — an unlisted failing case, or
    // a listed case that passes. At M0 every case is a listed expected
    // failure, so there are no harness errors.
    if !result.errors.isEmpty {
      for e in result.errors.prefix(20) { print("HARNESS-ERROR: \(e)") }
    }
    XCTAssertEqual(result.errors.count, 0, "conformance harness errors (\(result.errors.count) total)")
  }

  private func conformanceRoot() throws -> URL {
    let thisFile = URL(fileURLWithPath: #filePath)
    let packageRoot = thisFile
      .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    return packageRoot.appendingPathComponent("Tests/Conformance")
  }
}