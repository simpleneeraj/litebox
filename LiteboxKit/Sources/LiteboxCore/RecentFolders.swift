import Foundation

public struct RecentFolders {
  private static let key = "recentFolders"
  private static let limit = 10

  private let defaults: UserDefaults

  public init(defaults: UserDefaults = .standard) {
    self.defaults = defaults
  }

  public var paths: [String] {
    defaults.stringArray(forKey: Self.key) ?? []
  }

  public func add(_ path: String) {
    let others = paths.filter { $0 != path }
    defaults.set(Array(([path] + others).prefix(Self.limit)), forKey: Self.key)
  }

  public func remove(_ path: String) {
    defaults.set(paths.filter { $0 != path }, forKey: Self.key)
  }
}
