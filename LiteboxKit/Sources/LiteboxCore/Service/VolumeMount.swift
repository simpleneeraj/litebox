public struct VolumeMount: Equatable, Sendable {
  public enum Source: Equatable, Sendable {
    case folder(String)
    case volume(String)
  }

  public let source: Source
  public let path: String
  public let isReadOnly: Bool

  public init(source: Source, path: String, isReadOnly: Bool = false) {
    self.source = source
    self.path = path
    self.isReadOnly = isReadOnly
  }
}
