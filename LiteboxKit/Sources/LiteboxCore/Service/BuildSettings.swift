public struct BuildSettings: Equatable, Sendable {
  public let folder: String
  public var dockerfile: String?
  public var target: String?
  public var arguments: [String: String] = [:]

  public init(folder: String) {
    self.folder = folder
  }
}
