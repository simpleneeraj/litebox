struct PublishedPort: Equatable, Sendable, Decodable {
  let hostPort: Int?
  var containerPort: Int?
  let count: Int?
  let proto: String?

  var mappings: [PortMapping] {
    guard let hostPort else { return [] }
    return (0..<(count ?? 1)).map {
      PortMapping(mac: hostPort + $0, container: (containerPort ?? hostPort) + $0, isUDP: proto == "udp")
    }
  }

  func covers(_ port: PortMapping) -> Bool {
    mappings.contains { $0.mac == port.mac && $0.isUDP == port.isUDP }
  }
}
