import Foundation

enum JSONText {
  static func document(_ value: some Encodable) throws -> String {
    try text(of: value, formatting: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
  }

  static func line(_ value: some Encodable) throws -> String {
    try text(of: value, formatting: [.sortedKeys, .withoutEscapingSlashes])
  }

  private static func text(
    of value: some Encodable, formatting: JSONEncoder.OutputFormatting
  ) throws -> String {
    let encoder = JSONEncoder()
    encoder.outputFormatting = formatting
    return String(decoding: try encoder.encode(value), as: UTF8.self)
  }
}
