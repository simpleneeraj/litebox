import Foundation

enum SecretValue {
  private static let shortestText = 4
  private static let shortestNumber = 6
  private static let plainWords = ["true", "false", "null", "none"]

  static func writtenForms(of value: String) -> Set<String> {
    let lines = value.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }
    return Set(lines.filter(isWorthHiding).flatMap { [$0, percentEncoded($0)] + jsonEncoded($0) })
  }

  private static func isWorthHiding(_ value: String) -> Bool {
    guard !plainWords.contains(value.lowercased()) else { return false }
    return value.count >= (value.allSatisfy(\.isNumber) ? shortestNumber : shortestText)
  }

  private static func percentEncoded(_ value: String) -> String {
    let unreserved = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
    return value.addingPercentEncoding(withAllowedCharacters: unreserved) ?? value
  }

  private static func jsonEncoded(_ value: String) -> [String] {
    let encoder = JSONEncoder()
    encoder.outputFormatting = .withoutEscapingSlashes
    return [JSONEncoder(), encoder].compactMap { encoder in
      (try? encoder.encode(value)).map { String(decoding: $0.dropFirst().dropLast(), as: UTF8.self) }
    }
  }
}
