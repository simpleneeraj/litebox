public struct Service: Identifiable, Equatable, Sendable {
  public let name: String
  public let kind: ServiceKind
  public let source: ServiceSource
  public let containerPort: Int?
  public let settings: ServiceSettings
  public internal(set) var state = ServiceState.off
  var platform: Platform?
  var composePort: Int?
  var portChoices = PortChoices()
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
    composePort = port
    scheme = kind.scheme
  }

  public var id: String { name }

  public var runsThroughRosetta: Bool { (platform ?? settings.platform) == .intel }

  public var macPort: Int? {
    composePort.flatMap(portChoices.macPort)
  }

  var publishedPorts: [PortMapping] {
    composePorts.compactMap { port in
      portChoices.macPort(for: port.mac).map {
        PortMapping(mac: $0, container: port.container, isUDP: port.isUDP)
      }
    }
  }

  private var composePorts: [PortMapping] {
    let main = composePort.flatMap { mac in
      containerPort.map { PortMapping(mac: mac, container: $0) }
    }
    return [main].compactMap(\.self) + settings.morePorts
  }

  mutating func choose(_ choice: PortChoice, insteadOf macPort: Int) {
    for port in composePorts where portChoices.macPort(for: port.mac) == macPort {
      portChoices.set(choice, for: port.mac)
    }
  }

  var withoutState: Service {
    var service = self
    service.state = .off
    service.platform = nil
    service.portChoices = PortChoices()
    return service
  }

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
