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

  /// The metazone name a zone belongs to at an instant, from the CLDR metaZones
  /// data, or nil when the zone has no metazone at that instant. The metaZones
  /// entries carry `_from`/`_to` wall-clock bounds (local time, "YYYY-MM-DD HH:MM");
  /// the instant is converted to the zone's local time and matched against them.
  static func metazone(for zone: String, at instant: Int) -> String? {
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
    // The zone's local time at the instant, as "YYYY-MM-DD HH:MM" (UTC when the
    // database is unavailable). The bounds are local wall-clock times, so this
    // compares like with like.
    let local = localString(zone: zone, instant: instant)
    // Find the entry whose [_from, _to) contains the local time. An entry with no
    // _from starts at the beginning of time; no _to ends at the end of time.
    var best: (mzone: String, from: String)?
    for entry in entries {
      guard let uses = entry["usesMetazone"] as? [String: Any],
        let mzone = uses["_mzone"] as? String
      else { continue }
      let from = uses["_from"] as? String
      let to = uses["_to"] as? String
      // The local time must be >= _from (when present) and < _to (when present).
      if let from = from, local < from { continue }
      if let to = to, local >= to { continue }
      // Among matching entries, prefer the one with the latest _from (the most
      // specific/recent range).
      if best == nil || (from ?? "") > (best!.from) {
        best = (mzone, from ?? "")
      }
    }
    return best?.mzone
  }

  /// The zone's local time at an instant as "YYYY-MM-DD HH:MM" (the wall-clock
  /// reading), using the swift-tz database's offset. Falls back to the UTC reading
  /// when the database or zone is unavailable.
  static func localString(zone: String, instant: Int) -> String {
    guard let z = database?.zone(named: zone) else {
      return utcString(instant)
    }
    let localInstant = Int64(instant) + Int64(offset(zone: zone, at: instant))
    return utcString(Int(localInstant))
  }

  /// The UTC time at an instant as "YYYY-MM-DD HH:MM".
  static func utcString(_ instant: Int) -> String {
    let seconds = Int64(instant)
    let days = seconds / 86400
    let rem = seconds % 86400
    let (year, month, day) = civilFromDays(days)
    let hour = rem / 3600
    let minute = (rem % 3600) / 60
    return String(format: "%04d-%02d-%02d %02d:%02d", year, month, day, hour, minute)
  }

  /// The proleptic Gregorian (year, month, day) from a day count since the Unix
  /// epoch, for the UTC fallback string.
  private static func civilFromDays(_ days: Int64) -> (Int, Int, Int) {
    // Howard Hinnant's civil_from_days algorithm.
    let z = days + 719468
    let era = (z >= 0 ? z : z - 146096) / 146097
    let doe = z - era * 146097
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
    let y = yoe + era * 400
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
    let mp = (5 * doy + 2) / 153
    let d = doy - (153 * mp + 2) / 5 + 1
    let m = mp + (mp < 10 ? 3 : -9)
    return (Int(y + (m <= 2 ? 1 : 0)), Int(m), Int(d))
  }

  /// The metazone name a zone belongs to, from the CLDR metaZones data, or nil
  /// when the zone has no metazone. (Instant-unaware; prefer metazone(for:at:).)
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