public struct PortConflict: Error, Equatable, Sendable {
  public let port: Int
  public let program: String
  public let processID: Int
  public let freePort: Int

  public init(port: Int, program: String, processID: Int, freePort: Int) {
    self.port = port
    self.program = program
    self.processID = processID
    self.freePort = freePort
  }
}
