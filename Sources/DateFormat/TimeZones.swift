// TimeZones.swift — Sources/DateFormat
//
// Lazily loads the swift-tz database once, so the library can look up a
// time zone's offset at an instant without Foundation's TimeZone. The
// database is loaded on first use and cached; a load failure leaves the
// database nil and the offset falls back to UTC.

import Foundation
import TZ

/// The swift-tz time zone database, loaded lazily on first use.
enum TimeZones {
  /// The loaded database, or nil when it could not be loaded.
  static let database: Database? = {
    do {
      return try Database.load()
    } catch {
      return nil
    }
  }()
}