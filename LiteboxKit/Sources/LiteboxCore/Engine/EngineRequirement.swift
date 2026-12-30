import Foundation

public enum EngineRequirement {
  public static let oldestVersion = "1.0"
  public static let installerAddress = "https://github.com/apple/container/releases"

  static func version(in text: String) -> String? {
    text.firstMatch(of: /version (\d+(?:\.\d+)*)/).map { String($0.1) }
  }

  static func accepts(_ version: String) -> Bool {
    version.compare(oldestVersion, options: .numeric) != .orderedAscending
  }
}
