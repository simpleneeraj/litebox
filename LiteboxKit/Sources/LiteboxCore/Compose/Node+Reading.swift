import Yams

extension Node {
  typealias Entry = (key: String, value: Node, line: Int)

  var line: Int { mark?.line ?? 1 }

  var isNull: Bool {
    guard let scalar else { return false }
    return scalar.style == .plain && ["", "~", "null"].contains(scalar.string)
  }

  var text: String? {
    isNull ? nil : scalar?.string
  }

  func entries() throws -> [Entry] {
    if isNull { return [] }
    guard let mapping else { throw invalid("Expected a list of names and values.") }
    return mapping.map { ($0.key.scalar?.string ?? "", $0.value, $0.key.line) }
  }

  func texts() throws -> [String] {
    if isNull { return [] }
    if let text { return [text] }
    guard let sequence else { throw invalid("Expected text or a list.") }
    return try sequence.map { try $0.requiredText() }
  }

  func items() throws -> [Node] {
    if isNull { return [] }
    guard let sequence else { throw invalid("Expected a list.") }
    return Array(sequence)
  }

  func requiredText() throws -> String {
    guard let scalar else { throw invalid("Expected text.") }
    return scalar.string
  }

  func invalid(_ reason: String) -> ComposeError {
    .invalid(line: line, reason: reason)
  }
}
