import Foundation

enum EnvFile {
  static func values(in file: URL) -> [String: String]? {
    guard let text = try? String(contentsOf: file, encoding: .utf8) else { return nil }
    return values(in: text)
  }

  static func values(in text: String) -> [String: String] {
    let pairs = text.split(whereSeparator: \.isNewline).compactMap(pair)
    return Dictionary(pairs) { $1 }
  }

  private static func pair(in line: Substring) -> (String, String)? {
    var line = line.trimmingCharacters(in: .whitespaces)
    guard !line.hasPrefix("#") else { return nil }
    if line.hasPrefix("export ") { line.removeFirst("export ".count) }
    guard let equals = line.firstIndex(of: "=") else { return nil }
    let name = line[..<equals].trimmingCharacters(in: .whitespaces)
    let value = line[line.index(after: equals)...].trimmingCharacters(in: .whitespaces)
    return (name, unquoted(value))
  }

  private static func unquoted(_ value: String) -> String {
    for quote in ["\"", "'"] where value.hasPrefix(quote) {
      let rest = value.dropFirst()
      guard let end = rest.lastIndex(of: Character(quote)) else { return value }
      return String(rest[..<end])
    }
    guard let comment = value.range(of: " #") else { return value }
    return value[..<comment.lowerBound].trimmingCharacters(in: .whitespaces)
  }
}
