// PluralRules.swift — Sources/DateFormat
//
// Evaluates the CLDR cardinal plural rules for a locale and a count (ROADMAP
// M4, relative times). The rules are the vendored CLDR 49.1
// `plurals-type-cardinal` rules (`data/cldr/plurals.json`), keyed by locale
// and plural category (`zero`, `one`, `two`, `few`, `many`, `other`).
//
// The rule expressions use the CLDR plural-rule syntax (LDML Part 3, "Plural
// Rules"): the operands `n` (the count), `i` (the visible fraction digits,
// integer part), `v` (the number of visible fraction digits), `w` (the number
// of visible digits), `f` (the visible fraction part), `t` (the visible
// fraction part without leading zeros), and `e` (the exponent). The operators
// are `=`, `!=`, `%`, the range `a..b`, `and`, `or`, `not`, and the modifiers
// `@integer`/`@decimal`. For the integer counts the relative-time formatter
// uses, `v` is 0 and the rules reduce to the integer forms; this evaluator
// implements the full operand set so the rules are faithful.
//
// The evaluation follows the CLDR spec's precedence: `not` binds tightest,
// then `%`, then `=`/`!=`, then the ranges, then `and`, then `or`.

/// Evaluates the CLDR cardinal plural rules for a locale and a count.
enum PluralRules {
  /// The plural category of `count` for `locale`, from the vendored CLDR
  /// plural rules. Returns "other" when the locale has no rules (the CLDR
  /// default) or the count matches no category.
  static func category(locale: String, count: Int) -> String {
    let rules = rulesForLocale(locale)
    // Evaluate each category's rule; the first match wins (the CLDR order is
    // zero, one, two, few, many, other, but the rules are mutually exclusive
    // for integers, so order does not matter except for "other", which is the
    // fallback).
    for (category, rule) in rules {
      if category == "other" { continue }
      if evaluate(rule: rule, count: count) {
        return category
      }
    }
    return "other"
  }

  /// The locale's plural rules (category → rule expression), from the vendored
  /// CLDR plurals table. The table is keyed by locale; a locale with no entry
  /// (or the root locale) has no rules and every count is "other".
  static func rulesForLocale(_ locale: String) -> [String: String] {
    let plurals = GeneratedSupplemental.plurals
    guard let table = plurals["plurals-type-cardinal"] as? [String: Any],
      let localeRules = table[locale] as? [String: Any]
    else {
      return [:]
    }
    var rules: [String: String] = [:]
    for (key, value) in localeRules {
      // The keys are "pluralRule-count-<category>".
      guard key.hasPrefix("pluralRule-count-"), let category = key.split(separator: "-").last.map(String.init) else {
        continue
      }
      if let rule = value as? String {
        rules[category] = rule
      }
    }
    return rules
  }

  /// The operands of a count for the plural-rule evaluation.
  struct Operands {
    /// n: the count.
    var n: Double
    /// i: the integer part's last digits (the count mod 10 for the integer rules;
    /// the CLDR `i` is the "integer" operand, the count with the fraction removed).
    var i: Int
    /// v: the number of visible fraction digits (0 for integers).
    var v: Int
    /// w: the number of visible digits.
    var w: Int
    /// f: the visible fraction part (0 for integers).
    var f: Int
    /// t: the visible fraction part without leading zeros (0 for integers).
    var t: Int
    /// e: the exponent (0 for integers in the normal range).
    var e: Int
  }

  /// Evaluate a CLDR plural-rule expression for a count. The expression is the
  /// rule before the `@integer`/`@decimal` modifier (the modifier is ignored;
  /// the relative-time formatter uses integer counts).
  static func evaluate(rule: String, count: Int) -> Bool {
    let operands = operands(for: count)
    // Strip the @integer/@decimal modifier and the examples.
    let expr = rule.split(separator: "@").first.map(String.init) ?? rule
    let trimmed = expr.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty {
      // An empty rule (the "other" category) matches everything.
      return true
    }
    return evaluateOr(expr: trimmed, operands: operands)
  }

  /// The operands for a count. For the integer counts the relative-time
  /// formatter uses, v=0, f=0, t=0, e=0, w=digitCount, i=count, n=count.
  static func operands(for count: Int) -> Operands {
    var ops = Operands(n: Double(count), i: count, v: 0, w: 0, f: 0, t: 0, e: 0)
    // w: the number of visible digits.
    ops.w = String(count).count
    // e: the exponent (the power of 10 of the most significant digit). For
    // integers in the normal range, e = w - 1.
    if ops.w > 0 {
      ops.e = ops.w - 1
    }
    return ops
  }

  // MARK: - Expression evaluation
  //
  // Precedence (CLDR spec): not > % > = / != > ranges (a..b) > and > or.
  // The grammar is:
  //   or       := and ("or" and)*
  //   and      := relation ("and" relation)*
  //   relation := mod ("=" mod | "!=" mod)?
  //   mod      := range ("% " range)?
  //   range    := operand (".." operand)?
  //   operand  := "not" operand | identifier | number | "(" or ")"

  private static func evaluateOr(expr: String, operands: Operands) -> Bool {
    // Split on "or" (word boundary).
    let parts = splitOnKeyword(expr, keyword: "or")
    if parts.count > 1 {
      for part in parts {
        if evaluateAnd(expr: part, operands: operands) {
          return true
        }
      }
      return false
    }
    return evaluateAnd(expr: expr, operands: operands)
  }

  private static func evaluateAnd(expr: String, operands: Operands) -> Bool {
    let parts = splitOnKeyword(expr, keyword: "and")
    if parts.count > 1 {
      for part in parts {
        if !evaluateRelation(expr: part, operands: operands) {
          return false
        }
      }
      return true
    }
    return evaluateRelation(expr: expr, operands: operands)
  }

  private static func evaluateRelation(expr: String, operands: Operands) -> Bool {
    let trimmed = expr.trimmingCharacters(in: .whitespaces)
    // Handle "!=" first (before "="). "!=" is two characters, so skip both.
    if let idx = findOperator(trimmed, op: "!=") {
      let left = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
      let afterOp = trimmed.index(idx, offsetBy: 2)
      let right = String(trimmed[afterOp...]).trimmingCharacters(in: .whitespaces)
      return evaluateComparison(left: left, right: right, operands: operands, equal: false)
    }
    if let idx = findOperator(trimmed, op: "=") {
      let left = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
      let right = String(trimmed[trimmed.index(after: idx)...]).trimmingCharacters(in: .whitespaces)
      return evaluateComparison(left: left, right: right, operands: operands, equal: true)
    }
    // No comparison: a range is true when the value is in the range; a bare
    // operand is true when non-zero.
    return evaluateMod(expr: trimmed, operands: operands) != 0
  }

  /// Compare the left and right sides of a `=`/`!=`. The right side may be a
  /// range "a..b" (the CLDR "i % 10 = 2..4" means "i % 10 is in [2,4]"), a
  /// single value, or an expression. The left side is a value (possibly with
  /// `%`).
  private static func evaluateComparison(left: String, right: String, operands: Operands, equal: Bool) -> Bool {
    let lhs = evaluateMod(expr: left, operands: operands)
    let trimmedRight = right.trimmingCharacters(in: .whitespaces)
    // A range on the right: "a..b" is true when lhs is in [a, b].
    if let idx = trimmedRight.range(of: "..") {
      let lo = evaluateOperand(expr: String(trimmedRight[..<idx.lowerBound]), operands: operands)
      let hi = evaluateOperand(expr: String(trimmedRight[idx.upperBound...]), operands: operands)
      let inRange = (lhs >= lo && lhs <= hi)
      return equal ? inRange : !inRange
    }
    // A negated range: "!= 12..14" is true when lhs is outside [12, 14].
    let rhs = evaluateMod(expr: right, operands: operands)
    return equal ? (lhs == rhs) : (lhs != rhs)
  }

  private static func evaluateMod(expr: String, operands: Operands) -> Int {
    let trimmed = expr.trimmingCharacters(in: .whitespaces)
    if let idx = findOperator(trimmed, op: "%") {
      let left = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
      let right = String(trimmed[trimmed.index(after: idx)...]).trimmingCharacters(in: .whitespaces)
      let lhs = evaluateRange(expr: left, operands: operands)
      let rhs = evaluateRange(expr: right, operands: operands)
      guard rhs != 0 else { return 0 }
      return lhs % rhs
    }
    return evaluateRange(expr: trimmed, operands: operands)
  }

  private static func evaluateRange(expr: String, operands: Operands) -> Int {
    let trimmed = expr.trimmingCharacters(in: .whitespaces)
    // Handle parentheses: a parenthesized boolean expression evaluates to 1/0.
    if trimmed.hasPrefix("(") && trimmed.hasSuffix(")") {
      let inner = String(trimmed.dropFirst().dropLast())
      return evaluateOr(expr: inner, operands: operands) ? 1 : 0
    }
    // Handle "not".
    if trimmed.hasPrefix("not ") {
      let inner = String(trimmed.dropFirst(4))
      return evaluateRange(expr: inner, operands: operands) == 0 ? 1 : 0
    }
    // A standalone range "a..b" evaluates to 1 when the operand is in [a, b].
    // (This form does not appear in the CLDR rules; the range appears on the
    // right of "=" and is handled by evaluateComparison.)
    if let idx = trimmed.range(of: "..") {
      let lo = evaluateOperand(expr: String(trimmed[..<idx.lowerBound]), operands: operands)
      let hi = evaluateOperand(expr: String(trimmed[idx.upperBound...]), operands: operands)
      return (lo <= hi) ? 1 : 0
    }
    return evaluateOperand(expr: trimmed, operands: operands)
  }

  private static func evaluateOperand(expr: String, operands: Operands) -> Int {
    let trimmed = expr.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return 0 }
    // A number.
    if let number = Int(trimmed) {
      return number
    }
    // An identifier.
    switch trimmed {
    case "n": return Int(operands.n)
    case "i": return operands.i
    case "v": return operands.v
    case "w": return operands.w
    case "f": return operands.f
    case "t": return operands.t
    case "e": return operands.e
    default: return 0
    }
  }

  // MARK: - Tokenizing helpers

  /// Split `expr` on a keyword ("and"/"or") at word boundaries, respecting
  /// parentheses. Returns the parts in order.
  private static func splitOnKeyword(_ expr: String, keyword: String) -> [String] {
    var parts: [String] = []
    var current = ""
    var depth = 0
    var i = expr.startIndex
    let kw = keyword.lowercased()
    let lower = expr.lowercased()
    while i < expr.endIndex {
      let c = expr[i]
      if c == "(" { depth += 1 }
      if c == ")" { depth -= 1 }
      if depth == 0 {
        // Check for the keyword at a word boundary.
        let rest = lower[i...]
        if rest.hasPrefix(kw) {
          let afterKeyword = expr.index(i, offsetBy: keyword.count)
          let prevBoundary = i == expr.startIndex || !isLetterDigit(expr[expr.index(before: i)])
          let nextBoundary = afterKeyword >= expr.endIndex || !isLetterDigit(expr[afterKeyword])
          if prevBoundary && nextBoundary {
            parts.append(current)
            current = ""
            i = afterKeyword
            continue
          }
        }
      }
      current.append(c)
      i = expr.index(after: i)
    }
    parts.append(current)
    return parts.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
  }

  private static func isLetterDigit(_ c: Character) -> Bool {
    return c.isLetter || c.isNumber
  }

  /// Find the index of an operator ("=", "!=", "%") in `expr`, respecting
  /// parentheses. Returns nil when the operator is not present.
  private static func findOperator(_ expr: String, op: String) -> String.Index? {
    var depth = 0
    var i = expr.startIndex
    while i < expr.endIndex {
      let c = expr[i]
      if c == "(" { depth += 1 }
      if c == ")" { depth -= 1 }
      if depth == 0 {
        let rest = expr[i...]
        if rest.hasPrefix(op) {
          // For "=", make sure it is not "!=" (the "!=" is handled first).
          if op == "=" {
            let next = expr.index(after: i)
            if next < expr.endIndex && expr[next] == "=" {
              // This is "==", skip (not a valid CLDR operator).
              i = expr.index(after: i)
              continue
            }
            // Make sure the previous char is not "!" (which would make it "!=").
            if i > expr.startIndex {
              let prev = expr.index(before: i)
              if expr[prev] == "!" {
                i = expr.index(after: i)
                continue
              }
            }
          }
          return i
        }
      }
      i = expr.index(after: i)
    }
    return nil
  }
}