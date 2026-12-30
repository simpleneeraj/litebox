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
