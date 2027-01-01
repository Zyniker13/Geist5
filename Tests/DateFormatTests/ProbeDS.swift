import XCTest
import DateFormat

final class ProbeDS: XCTestCase {
  func testProbe() {
    let ar = DateFormat(locale: "ar", timeZone: "Europe/London")
    print("ar full/full London(951782400):", ar.format(instant: 951782400, dateStyle: "full", timeStyle: "full") ?? "nil")
  }
}
