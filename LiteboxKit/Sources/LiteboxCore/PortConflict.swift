public struct PortConflict: Error, Equatable, Sendable {
  public let port: Int
  public let owner: PortOwner?
  public let freePort: Int

  public init(port: Int, owner: PortOwner?, freePort: Int) {
    self.port = port
    self.owner = owner
    self.freePort = freePort
  }
}

extension PortConflict {
  public var title: String { "Port \(port) is taken" }

  public func reason(for service: String) -> String {
    guard let owner else { return "Another program is using it, so \(service) can’t start." }
    return "\(owner.program) (process \(owner.processID)) is using it, so \(service) can’t start."
  }
}
