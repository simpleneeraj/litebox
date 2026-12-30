import Yams

struct Variables {
  let values: [String: String]
  private(set) var empty: [String] = []
  private(set) var secretDefaults: [String] = []

  init(values: [String: String]) {
    self.values = values
  }

  mutating func expand(_ node: Node) throws -> Node {
    switch node {
    case .scalar(var scalar):
      guard scalar.string.contains("$") else { return node }
      scalar.string = try expand(scalar.string)
      scalar.style = .doubleQuoted
      return .scalar(scalar)
    case .sequence(let sequence):
      return .sequence(.init(try sequence.map { try expand($0) }, .implicit, .any, sequence.mark))
    case .mapping(let mapping):
      return .mapping(.init(try expandedPairs(in: mapping), .implicit, .any, mapping.mark))
    case .alias:
      return node
    }
  }

  mutating func expand(_ text: String) throws -> String {
    var result = ""
    var rest = Substring(text)
    while let dollar = rest.firstIndex(of: "$") {
      result += rest[..<dollar]
      rest = rest[rest.index(after: dollar)...]
      if rest.first == "$" {
        result += "$"
        rest = rest.dropFirst()
      } else if rest.first == "{", let end = closingBrace(in: rest) {
        result += try value(ofExpression: rest[rest.index(after: rest.startIndex)..<end])
        rest = rest[rest.index(after: end)...]
      } else {
        let name = rest.prefix(while: isNamePart)
        result += name.isEmpty ? "$" : value(of: String(name))
        rest = rest.dropFirst(name.count)
      }
    }
    return result + rest
  }

  private mutating func expandedPairs(in mapping: Node.Mapping) throws -> [(Node, Node)] {
    var pairs: [(Node, Node)] = []
    var merged: [(Node, Node)] = []
    for (key, value) in mapping {
      let value = try expand(value)
      if key.scalar?.string == "<<" {
        merged += (value.sequence.map(Array.init) ?? [value]).flatMap { $0.mapping.map(Array.init) ?? [] }
      } else {
        pairs.append((key, value))
      }
    }
    for (key, value) in merged where !pairs.contains(where: { $0.0 == key }) {
      pairs.append((key, value))
    }
    return pairs
  }

  private mutating func value(ofExpression expression: Substring) throws -> String {
    let name = String(expression.prefix(while: isNamePart))
    var rule = expression.dropFirst(name.count)
    let treatsEmptyAsMissing = rule.first == ":"
    if treatsEmptyAsMissing { rule = rule.dropFirst() }
    let isMissing = treatsEmptyAsMissing && values[name]?.isEmpty == true
    let current = isMissing ? nil : values[name]
    let word = String(rule.dropFirst())
    switch rule.first {
    case "-": return try current ?? defaultValue(word, of: name)
    case "+": return try current == nil ? "" : expand(word)
    case "?":
      guard let current else { throw ComposeError.missingVariable(name: name, message: word) }
      return current
    default: return value(of: name)
    }
  }

  private mutating func defaultValue(_ word: String, of name: String) throws -> String {
    let value = try expand(word)
    if Secrets.isSecret(name: name) { secretDefaults.append(value) }
    return value
  }

  private mutating func value(of name: String) -> String {
    if let value = values[name] { return value }
    if !empty.contains(name) { empty.append(name) }
    return ""
  }

  private func closingBrace(in text: Substring) -> Substring.Index? {
    var depth = 0
    for index in text.indices {
      if text[index] == "{" { depth += 1 }
      if text[index] == "}" { depth -= 1 }
      if depth == 0 { return index }
    }
    return nil
  }

  private func isNamePart(_ character: Character) -> Bool {
    character.isASCII && (character.isLetter || character.isNumber || character == "_")
  }
}
