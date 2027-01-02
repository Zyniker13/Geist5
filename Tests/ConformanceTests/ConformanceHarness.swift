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

  /// Format a case through the library. The offset comes from the swift-tz
  /// database for the case's zone.
  private static func formatWithLibrary(_ c: FixtureCase) -> String {
    let fmt = DateFormat(locale: c.locale, timeZone: c.timeZone)
    switch c.kind {
    case "pattern":
      guard let pattern = c.detail["pattern"] else { return "" }
      return fmt.format(instant: c.instant, pattern: pattern) ?? ""
    case "dateTimeStyle":
      guard let dateStyle = c.detail["dateStyle"], let timeStyle = c.detail["timeStyle"] else { return "" }
      return fmt.format(instant: c.instant, dateStyle: dateStyle, timeStyle: timeStyle) ?? ""
    case "skeleton":
      guard let skeleton = c.detail["skeleton"] else { return "" }
      return fmt.format(instant: c.instant, skeleton: skeleton) ?? ""
    case "interval":
      // An interval case carries "from" and "to" (seconds since 1970) and a
      // skeleton. The harness's `instant` field holds the "from" instant; the
      // "to" instant is in the detail.
      guard let skeleton = c.detail["skeleton"], let toStr = c.detail["to"], let to = Int(toStr) else { return "" }
      return fmt.format(fromInstant: c.instant, toInstant: to, skeleton: skeleton) ?? ""
    case "relative":
      // A relative-time case carries "offset", "unit", "style", and "numeric".
      guard let offsetStr = c.detail["offset"], let offset = Int(offsetStr),
        let unitStr = c.detail["unit"], let unit = RelativeFormatter.Unit(rawValue: unitStr),
        let styleStr = c.detail["style"], let style = relativeStyle(styleStr),
        let numericStr = c.detail["numeric"], let numeric = Bool(numericStr)
      else { return "" }
      return fmt.formatRelative(offset: offset, unit: unit, style: style, numeric: numeric)
    default:
      return ""
    }
  }

  /// Map a relative-time style string to the `RelativeFormatter.Style`.
  private static func relativeStyle(_ s: String) -> RelativeFormatter.Style? {
    switch s {
    case "long": return .long
    case "short": return .short
    case "narrow": return .narrow
    default: return nil
    }
  }
}