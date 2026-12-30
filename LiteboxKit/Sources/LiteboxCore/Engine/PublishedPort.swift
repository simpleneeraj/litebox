struct PublishedPort: Equatable, Sendable, Decodable {
  let hostPort: Int?
  let count: Int?
  let proto: String?

  func covers(_ port: PortMapping) -> Bool {
    guard let hostPort, (proto == "udp") == port.isUDP else { return false }
    return (hostPort..<hostPort + (count ?? 1)).contains(port.mac)
  }
}
