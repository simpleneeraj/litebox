public struct Service: Identifiable, Equatable, Sendable {
  public let name: String
  public let kind: ServiceKind
  public let source: String
  public let containerPort: Int
  public let environment: [String: String]
  public internal(set) var macPort: Int?
  public internal(set) var state = ServiceState.off

  public init(
    name: String, kind: ServiceKind, source: String, port: Int, environment: [String: String] = [:]
  ) {
    self.name = name
    self.kind = kind
    self.source = source
    containerPort = port
    macPort = port
    self.environment = environment
  }

  public var id: String { name }

  public var host: String? {
    macPort.map { "localhost:\($0)" }
  }

  public var addressFromMac: String? {
    host.map { "\(kind.scheme)://\($0)" }
  }

  public var addressFromServices: String {
    "\(kind.scheme)://\(name):\(containerPort)"
  }
}
