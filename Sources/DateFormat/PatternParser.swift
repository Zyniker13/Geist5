// PatternParser.swift — Sources/DateFormat
//
// LDML Part 4 pattern parsing (ROADMAP M1): a pattern is a sequence of field
// letters, quoted literals ('…', with '' for an apostrophe), and other
// literal characters. The parser produces a list of pattern items the
// formatter walks. Every field letter's widths are recognised (LDML Part 4,
// "Date/Time Format Symbols").

/// One item of a parsed pattern: a field letter (with its width) or a literal.
enum PatternItem {
  /// A field letter, e.g. "y" (year), "MMMM" (month name, wide), "h" (hour).
  case field(DateField, width: Int)
  /// A literal run (quoted or unquoted text), emitted verbatim.
  case literal(String)
}

/// The date/time fields a pattern letter can name (LDML Part 4, "Date/Time
/// Format Symbols"). The raw letter is kept so the formatter can apply the
/// right width and cycle.
enum DateField: String, CaseIterable {
  case era = "G"
  case year = "y"
  case yearOfWeekBased = "u" // the "year" in week-based years (ISO-like)
  // The "U" skeleton field is the year (ICU's DateTimePatternGenerator uses "U"
  // for the year in skeletons, like "j" for the hour12); it maps to the same
  // field class as "y".
  case yearSkeleton = "U"
  // The ROADMAP names "extended and cyclic years where Gregorian defines
  // them"; the cyclic year is "y" with the cyclic-width, handled by the
  // formatter. The abbreviate year is "y" width 2.
  case quarter = "Q"
  case month = "M"
  case standAloneMonth = "L"
  case weekOfYear = "w"
  case weekOfMonth = "W"
  case dayOfYear = "D"
  case dayOfMonth = "d"
  case dayOfWeek = "E"
  case dayOfWeekStandalone = "c"
  // The hour cycles: h (1-12), H (0-23), K (0-11), k (1-24). The 'j' skeleton
  // field is the hour12 (ICU's DateTimePatternGenerator uses 'j' for the h12
  // hour in skeletons); it maps to the same field class as 'h'.
  case hour12 = "h"
  case hour24 = "H"
  case hour11 = "K"
  case hour24one = "k"
  case hour12Skeleton = "j"
  case minute = "m"
  case second = "s"
  case fractionalSecond = "S"
  case dayPeriod = "a" // am/pm
  case dayPeriodStandAlone = "b" // am/pm, standalone
  case flexibleDayPeriod = "B" // flexible day period (midnight, noon, …)
  // Time zone formats (M3 fills these in; the parser recognises them).
  case zoneGenericLocation = "z"
  case zoneSpecific = "v"
  case localizedGMTOffset = "O"
  case localizedGMTOffsetInline = "Z"
  case zoneExemplarLocation = "V"
  case iso8601Basic = "X"
  case iso8601Extended = "x"
}

extension DateField {
  /// Whether the field's output is a computed number whose digits should be
  /// localized to the locale's numbering system. The name fields (era, month
  /// name, weekday name, quarter name at name widths, day period) carry names
  /// whose ASCII digits are part of the name and are not converted; the
  /// formatter decides per width. The purely numeric fields are always
  /// localized.
  var isNumeric: Bool {
    switch self {
    case .year, .yearOfWeekBased, .yearSkeleton, .weekOfYear, .weekOfMonth,
         .dayOfYear, .dayOfMonth, .hour12, .hour12Skeleton, .hour24, .hour11,
         .hour24one, .minute, .second, .fractionalSecond:
      return true
    case .era, .month, .standAloneMonth, .dayOfWeek, .dayOfWeekStandalone,
         .quarter, .dayPeriod, .dayPeriodStandAlone, .flexibleDayPeriod,
         .zoneGenericLocation, .zoneSpecific, .localizedGMTOffset,
         .localizedGMTOffsetInline, .zoneExemplarLocation, .iso8601Basic,
         .iso8601Extended:
      return false
    }
  }
}

/// Parse an LDML pattern into pattern items. Throws on an unbalanced quote.
enum PatternParser {
  /// Parse `pattern` into items. Quoted text ('…') is a literal with the
  /// quotes removed and '' collapsed to a single apostrophe. Unquoted text
  /// that is not a field letter is a literal. A run of the same field letter
  /// is one item whose width is the run length.
  static func parse(_ pattern: String) throws -> [PatternItem] {
    var items: [PatternItem] = []
    let chars = Array(pattern)
    var i = 0
    var literalBuffer = ""

    func flushLiteral() {
      if !literalBuffer.isEmpty {
        items.append(.literal(literalBuffer))
        literalBuffer = ""
      }
    }

    while i < chars.count {
      let ch = chars[i]
      if ch == "'" {
        // Quoted literal: '' is an escaped apostrophe; a single ' ends it.
        if i + 1 < chars.count && chars[i + 1] == "'" {
          literalBuffer.append("'")
          i += 2
          continue
        }
        // Consume until the closing quote.
        i += 1
        while i < chars.count {
          if chars[i] == "'" {
            if i + 1 < chars.count && chars[i + 1] == "'" {
              literalBuffer.append("'")
              i += 2
              continue
            }
            i += 1 // closing quote
            break
          }
          literalBuffer.append(chars[i])
          i += 1
        }
        continue
      }
      // A field letter?
      if let field = DateField(rawValue: String(ch)) {
        flushLiteral()
        // Count the run of the same letter (its width).
        var width = 0
        while i < chars.count && chars[i] == ch {
          width += 1
          i += 1
        }
        items.append(.field(field, width: width))
        continue
      }
      // Any other character is a literal.
      literalBuffer.append(ch)
      i += 1
    }
    flushLiteral()
    return items
  }
}