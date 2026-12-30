import Foundation

public struct Secrets: Sendable {
  public static let mask = "••••"

  private static let words = ["KEY", "TOKEN", "SECRET", "PASSWORD"]

  private let values: [String]

  public init() {
    values = []
  }

  public init(_ project: Project) {
    let named = project.services.flatMap { service in
      Self.values(in: service.settings.environment) + Self.values(in: service.source.buildArguments)
    }
    values = Set(named + project.secretVariables).flatMap(SecretValue.writtenForms).sorted {
      $0.count > $1.count
    }
  }

  public func hide(in text: String) -> String {
    let ranges =
      values.flatMap(text.ranges) + (Self.mentionsSecret(text) ? SecretPattern.ranges(in: text) : [])
    return Self.masking(ranges, in: text)
  }

  static func isSecret(name: String) -> Bool {
    mentionsSecret(name)
  }

  private static func mentionsSecret(_ text: String) -> Bool {
    let text = text.uppercased()
    return words.contains(where: text.contains)
  }

  static func values(in variables: [String: String]) -> [String] {
    variables.filter { isSecret(name: $0.key) }.map(\.value)
  }

  private static func masking(_ ranges: [Range<String.Index>], in text: String) -> String {
    var result = ""
    var position = text.startIndex
    var end = text.startIndex
    for range in ranges.sorted(by: { $0.lowerBound < $1.lowerBound }) {
      if range.lowerBound >= end {
        result += text[position..<range.lowerBound] + mask
      }
      end = max(end, range.upperBound)
      position = end
    }
    return result + text[position...]
  }
}
