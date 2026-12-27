// ConformanceHarness.swift — Tests/ConformanceTests
//
// The conformance harness: reads Tests/Conformance/fixtures.json, runs every
// case through the library, and compares. At M0 the library formats nothing,
// so every case is an expected failure listed in expected-failures.txt. The
// harness fails on any failing case the list doesn't name, and on any listed
// case that passes, so the list only ever shrinks.

import Foundation
import DateFormat

/// One fixture case, as read from fixtures.json.
struct FixtureCase {
  let locale: String
  let timeZone: String
  let instant: Int
  let kind: String
  /// The case's identifying fields beyond locale/timeZone/instant/kind (the
  /// style, skeleton, etc.), used to build the expected-failures key.
  let detail: [String: String]
  let expected: String
}

/// The result of running the whole suite.
struct HarnessResult {
  var total = 0
  var passes = 0
  var errors: [String] = []
}

enum ConformanceHarness {
  /// Read the fixtures and the expected-failures list, run every case, and
  /// report. `root` is the Tests/Conformance directory.
  static func runAll(root: URL) -> HarnessResult {
    var result = HarnessResult()
    let fixturesURL = root.appendingPathComponent("fixtures.json")
    let expectedURL = root.appendingPathComponent("expected-failures.txt")

    guard let data = try? Data(contentsOf: fixturesURL),
      let rootObj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let cases = rootObj["cases"] as? [[String: Any]]
    else {
      result.errors.append("could not read fixtures.json")
      return result
    }

    // The expected-failures list: one case and reason per line.
    var expectedFailures = Set<String>()
    if let content = try? String(contentsOf: expectedURL, encoding: .utf8) {
      for line in content.split(separator: "\n") {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty || trimmed.hasPrefix("#") { continue }
        // The key is everything before the first tab or " — " separator.
        let key = trimmed.split(whereSeparator: { $0 == "\t" }).first.map(String.init) ?? trimmed
        expectedFailures.insert(key)
      }
    }

    for case_ in cases {
      guard let locale = case_["locale"] as? String,
        let timeZone = case_["timeZone"] as? String,
        let instant = case_["instant"] as? Int,
        let kind = case_["kind"] as? String,
        let expected = case_["expected"] as? String
      else {
        result.errors.append("malformed fixture case")
        continue
      }
      result.total += 1
      var detail: [String: String] = [:]
      for (key, value) in case_ where key != "locale" && key != "timeZone" && key != "instant" && key != "kind" && key != "expected" {
        if let s = value as? String { detail[key] = s }
      }
      let fixtureCase = FixtureCase(
        locale: locale, timeZone: timeZone, instant: instant,
        kind: kind, detail: detail, expected: expected
      )

      // At M0 the library formats nothing: the formatted output is the empty
      // string (the library has no formatter yet). A case "passes" only when
      // the expected output is also empty, which never happens, so every case
      // is an expected failure.
      let actual = formatWithLibrary(fixtureCase)
      let key = failureKey(fixtureCase)
      if actual == expected {
        result.passes += 1
        if expectedFailures.contains(key) {
          result.errors.append("listed case passes (the list only shrinks): \(key)")
        }
      } else {
        if !expectedFailures.contains(key) {
          result.errors.append("unlisted failure: \(key)")
        }
      }
    }
    return result
  }

  /// The key used in expected-failures.txt for a case: locale, timeZone,
  /// instant, kind, and the detail fields, joined by "|".
  static func failureKey(_ c: FixtureCase) -> String {
    var parts = [c.locale, c.timeZone, String(c.instant), c.kind]
    for key in c.detail.keys.sorted() {
      parts.append("\(key)=\(c.detail[key]!)")
    }
    return parts.joined(separator: "|")
  }

  /// Format a case through the library. At M1 the library formats explicit
  /// patterns (the `pattern` kind); every other kind is still an expected
  /// failure (the library has no style/skeleton/interval/relative formatter
  /// yet). The offset is UTC for the fixture instants (the fixtures use
  /// Etc/UTC and the listed zones; M1 formats with offset 0, so only the
  /// Etc/UTC cases can pass — the rest stay expected failures until M3 wires
  /// the real zone offsets).
  private static func formatWithLibrary(_ c: FixtureCase) -> String {
    guard c.kind == "pattern", let pattern = c.detail["pattern"] else {
      // M0/M1: the library formats nothing for styles, skeletons, intervals,
      // or relative times yet.
      return ""
    }
    // M1: format the explicit pattern. The fixtures' instants are in the
    // listed zones; M1 formats with offset 0 (UTC), so only Etc/UTC cases can
    // match. The harness records the rest as expected failures.
    let fmt = DateFormat(locale: c.locale, timeZone: c.timeZone)
    return fmt.format(instant: c.instant, pattern: pattern, offsetSeconds: 0) ?? ""
  }
}