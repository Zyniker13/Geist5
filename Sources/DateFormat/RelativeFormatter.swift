// RelativeFormatter.swift — Sources/DateFormat
//
// Formats a relative time ("in 5 days", "yesterday", "3 hours ago") for a locale,
// from the vendored CLDR dateFields data (ROADMAP M4). The algorithm follows ICU's
// `RelativeDateTimeFormatter` (icu4c `reldatefmt.cpp`):
//
// 1. The style (long/short/narrow) selects the field's data: the CLDR field type
//    suffix "" (long), "-short" (short), "-narrow" (narrow). The locale's field
//    data (`dateFields.json`) carries the `relative-type-<offset>` words (the
//    "yesterday"/"tomorrow"/"last week" forms) and the `relativeTime-type-<past/future>`
//    `relativeTimePattern-count-<plural>` numeric patterns.
// 2. The words form (`format`): when the offset is -2…2 and the unit has a
//    `relative-type-<offset>` word, that word is used ("yesterday", "today",
//    "tomorrow", "last week", "this week", "next week"). Otherwise the numeric
//    form is used.
// 3. The numeric form (`formatNumeric`): the `relativeTime-type-<past/future>`
//    pattern for the offset's direction, with the `{0}` placeholder replaced by
//    the count and the plural category selected by the CLDR plural rules.
//
// The units are year, quarter, month, week, day, hour, minute, second (the
// `UDRelativeDateTimeUnit` relative units, not the day-of-week absolute units).

/// Formats a relative time for a locale, from the CLDR dateFields data.
public struct RelativeFormatter {
  let localeData: LocaleDateData
  let locale: String

  /// The relative unit.
  public enum Unit: String {
    case year
    case quarter
    case month
    case week
    case day
    case hour
    case minute
    case second
  }

  /// The format style.
  public enum Style {
    case long
    case short
    case narrow
  }

  /// The CLDR field-type suffix for a style.
  static func fieldSuffix(for style: Style) -> String {
    switch style {
    case .long: return ""
    case .short: return "-short"
    case .narrow: return "-narrow"
    }
  }

  /// Format a relative time: `offset` units from now (positive = future,
  /// negative = past), in the given style and unit.
  ///
  /// - parameters:
  ///   - offset: the amount of units from now (positive future, negative past).
  ///   - unit: the relative unit.
  ///   - style: the format style (long/short/narrow).
  ///   - numeric: when true, force the numeric form ("in 5 days"); when false,
  ///     use the words form for the -2…2 offsets that have a `relative-type`
  ///     word ("yesterday", "today", "tomorrow") and the numeric form otherwise.
  func format(offset: Int, unit: Unit, style: Style, numeric: Bool) -> String {
    let fields = localeData.dateFields?["fields"] as? [String: Any]
    let fieldKey = unit.rawValue + RelativeFormatter.fieldSuffix(for: style)
    guard let fieldData = fields?[fieldKey] as? [String: Any] else {
      // No field data for this style: fall back to the long style.
      return formatNumeric(offset: offset, unit: unit, style: .long, fields: fields)
    }

    // The words form: the relative-type-<offset> word for offsets -2…2.
    if !numeric {
      let offsetKey = "relative-type-\(offset)"
      if let word = fieldData[offsetKey] as? String {
        return word
      }
    }

    return formatNumeric(offset: offset, unit: unit, style: style, fields: fields)
  }

  /// The numeric form: the `relativeTime-type-<past/future>` pattern with the
  /// `{0}` placeholder replaced by the count and the plural category selected
  /// by the CLDR plural rules.
  private func formatNumeric(offset: Int, unit: Unit, style: Style, fields: [String: Any]?) -> String {
    let fieldKey = unit.rawValue + RelativeFormatter.fieldSuffix(for: style)
    guard let fieldData = fields?[fieldKey] as? [String: Any] else {
      return ""
    }
    // The direction: past (negative offset) or future (positive offset). An
    // offset of 0 is the future direction in ICU (the "this hour"/"now" words
    // are the words form; the numeric form of 0 uses the future pattern).
    let direction = offset < 0 ? "past" : "future"
    let directionKey = "relativeTime-type-\(direction)"
    guard let directionData = fieldData[directionKey] as? [String: Any] else {
      return ""
    }
    // The count for the plural rules: the absolute value of the offset.
    let count = abs(offset)
    let category = PluralRules.category(locale: locale, count: count)
    // The plural pattern key: "relativeTimePattern-count-<category>".
    let patternKey = "relativeTimePattern-count-\(category)"
    guard let pattern = directionData[patternKey] as? String else {
      // Fall back to "other" when the category has no pattern.
      guard let otherPattern = directionData["relativeTimePattern-count-other"] as? String else {
        return ""
      }
      return substituteCount(otherPattern, count: count)
    }
    return substituteCount(pattern, count: count)
  }

  /// Replace the `{0}` placeholder in a relative-time pattern with the localized
  /// count.
  private func substituteCount(_ pattern: String, count: Int) -> String {
    // Localize the count's digits to the locale's numbering system.
    let countText = localizeDigits(String(count))
    return pattern.replacingOccurrences(of: "{0}", with: countText)
  }

  /// Convert the ASCII digits in `text` to the locale's numbering system's
  /// digits. (Mirrors PatternFormatter.localizeDigits.)
  private func localizeDigits(_ text: String) -> String {
    let system = localeData.numberingSystem
    guard system != "latn" else { return text }
    let systems = GeneratedSupplemental.numberingSystems
    guard let systemData = systems[system] as? [String: Any],
      let digits = systemData["_digits"] as? String,
      digits.count == 10
    else {
      return text
    }
    var out = ""
    out.reserveCapacity(text.count)
    for scalar in text.unicodeScalars {
      if scalar.value >= 0x30 && scalar.value <= 0x39 {
        let index = Int(scalar.value - 0x30)
        let digitIndex = digits.index(digits.startIndex, offsetBy: index)
        out.append(digits[digitIndex])
      } else {
        out.unicodeScalars.append(scalar)
      }
    }
    return out
  }
}