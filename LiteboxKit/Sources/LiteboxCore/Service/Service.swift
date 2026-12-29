public struct Service: Identifiable, Equatable, Sendable {
  public let name: String
  public let kind: ServiceKind
  public let source: ServiceSource
  public let containerPort: Int?
  public let settings: ServiceSettings
  public internal(set) var macPort: Int?
  public internal(set) var state = ServiceState.off
  var scheme: String

  public init(
    name: String, kind: ServiceKind, source: ServiceSource, port: Int?,
    settings: ServiceSettings = ServiceSettings()
  ) {
    self.name = name
    self.kind = kind
    self.source = source
    self.settings = settings
    containerPort = port
    macPort = port
    scheme = kind.scheme
  }

  public var id: String { name }

  public var host: String? {
    macPort.map { "localhost:\($0)" }
  }

  public var addressFromMac: String? {
    host.map { "\(scheme)://\($0)" }
  }

  public var addressFromServices: String? {
    containerPort.map { "\(scheme)://\(name):\($0)" }
  }
}
