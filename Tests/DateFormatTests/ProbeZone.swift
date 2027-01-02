import XCTest
import DateFormat

final class ProbeZone: XCTestCase {
  func testProbe() {
    for loc in ["root", "ko", "el", "hi", "ja", "en-IN"] {
      let f = DateFormat(locale: loc, timeZone: "Etc/UTC")
      print("\(loc) Hmv(0):", f.format(instant: 0, skeleton: "Hmv") ?? "nil")
      print("\(loc) hmsz(0):", f.format(instant: 0, skeleton: "hmsz") ?? "nil")
      print("\(loc) hv(0):", f.format(instant: 0, skeleton: "hv") ?? "nil")
    }
  }
}
