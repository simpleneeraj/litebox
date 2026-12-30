import Foundation
import Testing

enum Fixture {
  static func data(_ name: String) throws -> Data {
    let url = try #require(
      Bundle.module.url(forResource: name, withExtension: "json", subdirectory: "Fixtures"))
    return try Data(contentsOf: url)
  }

  static func imageError(_ name: String) throws -> String {
    try #require(JSONDecoder().decode([String: String].self, from: data("image-errors"))[name])
  }
}
