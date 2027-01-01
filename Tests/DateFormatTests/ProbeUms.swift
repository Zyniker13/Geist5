import XCTest
import DateFormat

final class ProbeUms: XCTestCase {
  func testProbe() {
    let de = DateFormat(locale: "de", timeZone: "Etc/UTC")
    let fr = DateFormat(locale: "fr", timeZone: "Etc/UTC")
    let ja = DateFormat(locale: "ja", timeZone: "Etc/UTC")
    print("de Ums(0):", de.format(instant: 0, skeleton: "Ums") ?? "nil")
    print("fr Ums(0):", fr.format(instant: 0, skeleton: "Ums") ?? "nil")
    print("ja Ums(0):", ja.format(instant: 0, skeleton: "Ums") ?? "nil")
  }
}
