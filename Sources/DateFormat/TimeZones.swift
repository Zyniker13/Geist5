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
    // The CLDR metaZones key the zones by their (older) CLDR names; the tz database
    // renamed some (Asia/Kolkata was Asia/Calcutta in the CLDR). When the zone is not
    // in the metaZones, try its canonical CLDR alias.
    let candidates = [zone] + (zoneAliases[zone] ?? [])
    for candidate in candidates {
      let parts = candidate.split(separator: "/")
      guard parts.count == 2 else { continue }
      let continent = String(parts[0])
      let city = String(parts[1])
      guard let continentEntry = timezone[continent] as? [String: Any],
        let entries = continentEntry[city] as? [[String: Any]]
      else { continue }
      if let result = metazone(entries: entries, zone: zone, instant: instant) {
        return result
      }
    }
    return nil
  }

  /// The known tz-database zone names whose CLDR metaZones key differs (the CLDR uses
  /// an older name). ICU resolves these via its keyTypeData typeAlias; the library
  /// carries the same small map so the metazone lookup finds the CLDR entry.
  private static let zoneAliases: [String: [String]] = [
    "Asia/Kolkata": ["Asia/Calcutta"],
  ]

  /// Find the metazone for a zone's metaZones entries at an instant. ICU parses the
  /// `_from`/`_to` bounds as UTC ("yyyy-MM-dd HH:mm") and compares them against the UTC
  /// instant; an entry with no bounds covers [1970-01-01 00:00 UTC, 9999-12-31 23:59 UTC],
  /// so instants before the epoch or after 9999 fall outside every metazone (the caller
  /// falls back to the localized GMT).
  private static func metazone(entries: [[String: Any]], zone: String, instant: Int) -> String? {
    // The instant as a UTC "YYYY-MM-dd HH:mm" string, compared lexicographically against
    // the bounds (which are also "YYYY-MM-dd HH:mm" UTC).
    let utc = utcString(instant)
    // The default coverage when an entry has no _from/_to: [1970-01-01 00:00, 9999-12-31 23:59].
    let defaultFrom = "1970-01-01 00:00"
    let defaultTo = "9999-12-31 23:59"
    var best: (mzone: String, from: String)?
    for entry in entries {
      guard let uses = entry["usesMetazone"] as? [String: Any],
        let mzone = uses["_mzone"] as? String
      else { continue }
      let from = uses["_from"] as? String ?? defaultFrom
      let to = uses["_to"] as? String ?? defaultTo
      // The UTC instant must be >= from and < to.
      if utc < from { continue }
      if utc >= to { continue }
      // Among matching entries, prefer the one with the latest _from (the most
      // specific/recent range).
      if best == nil || from > best!.from {
        best = (mzone, from)
      }
    }
    return best?.mzone
  }

  /// The UTC time at an instant as "YYYY-MM-DD HH:MM". Negative instants (before the
  /// epoch) use floor division so the day and time-of-day are correct (Swift's `/` and
  /// `%` truncate toward zero, which would put -1s at 1970-01-01 00:00 instead of
  /// 1969-12-31 23:59).
  static func utcString(_ instant: Int) -> String {
    let seconds = Int64(instant)
    // Floor division for the day count and the remainder (both non-negative).
    var days = seconds / 86400
    var rem = seconds % 86400
    if rem < 0 {
      days -= 1
      rem += 86400
    }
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

  /// Whether the zone uses standard time around an instant, per ICU's `useStandard`
  /// check in `tzgnames.cpp` `formatGenericNonLocationName`: true when no DST transition
  /// falls within 184 days (`kDstCheckRange`) before or after the instant. The `v` field
  /// uses the metazone standard name when this is true and the generic name otherwise.
  static func usesStandardTime(zone: String, at instant: Int) -> Bool {
    guard let z = database?.zone(named: zone) else { return true }
    let i = Int64(instant)
    let range: Int64 = 184 * 86400
    let near = z.transitions(inRange: i - range, to: i + range)
    return !near.contains { $0.isDST }
  }

  /// Whether the zone is in daylight saving time at an instant.
  static func isDST(zone: String, at instant: Int) -> Bool {
    guard let z = database?.zone(named: zone) else { return false }
    return z.localTime(at: Int64(instant)).isDST
  }
}