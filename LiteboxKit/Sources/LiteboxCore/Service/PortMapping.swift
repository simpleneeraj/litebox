public struct PortMapping: Equatable, Sendable {
  public let mac: Int
  public let container: Int
  public let isUDP: Bool

  public init(mac: Int, container: Int, isUDP: Bool = false) {
    self.mac = mac
    self.container = container
    self.isUDP = isUDP
  }
}
