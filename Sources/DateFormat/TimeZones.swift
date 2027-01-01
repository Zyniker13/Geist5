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

  /// The metazone name a zone belongs to, from the CLDR metaZones data, or nil
  /// when the zone has no metazone.
  static func metazone(for zone: String) -> String? {
    let metaZones = GeneratedSupplemental.metaZones
    guard let info = metaZones["metazoneInfo"] as? [String: Any],
      let timezone = info["timezone"] as? [String: Any]
    else { return nil }
    let parts = zone.split(separator: "/")
    guard parts.count == 2 else { return nil }
    let continent = String(parts[0])
    let city = String(parts[1])
    guard let continentEntry = timezone[continent] as? [String: Any],
      let entries = continentEntry[city] as? [[String: Any]]
    else { return nil }
    // The metazoneInfo entries may have _from/_to bounds; for now take the
    // first entry's metazone (the bounds refinement lands with the historical
    // offsets).
    for entry in entries {
      if let uses = entry["usesMetazone"] as? [String: Any],
        let mzone = uses["_mzone"] as? String
      {
        return mzone
      }
    }
    return nil
  }

  /// The zone's UTC offset east of UTC at an instant, or 0 when unknown.
  static func offset(zone: String, at instant: Int) -> Int {
    guard let z = database?.zone(named: zone) else { return 0 }
    return z.localTime(at: Int64(instant)).offset
  }

  /// Whether the zone is in daylight saving time at an instant.
  static func isDST(zone: String, at instant: Int) -> Bool {
    guard let z = database?.zone(named: zone) else { return false }
    return z.localTime(at: Int64(instant)).isDST
  }
}