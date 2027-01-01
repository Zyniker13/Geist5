import XCTest
import DateFormat

final class ProbeFaGreg: XCTestCase {
  func testProbe() {
    // The library formats the fa locale. What calendar does it use?
    let fa = DateFormat(locale: "fa", timeZone: "Etc/UTC")
    print("fa pattern 'y MMMM d, EEEE'(0):", fa.format(instant: 0, pattern: "y MMMM d, EEEE") ?? "nil")
    print("fa full/full(0):", fa.format(instant: 0, dateStyle: "full", timeStyle: "full") ?? "nil")
    let th = DateFormat(locale: "th", timeZone: "Etc/UTC")
    print("th pattern 'y MMMM d, EEEE'(0):", th.format(instant: 0, pattern: "y MMMM d, EEEE") ?? "nil")
    print("th full/full(0):", th.format(instant: 0, dateStyle: "full", timeStyle: "full") ?? "nil")
  }
}
