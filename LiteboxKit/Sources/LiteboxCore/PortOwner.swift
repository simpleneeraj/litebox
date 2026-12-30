public struct PortOwner: Equatable, Sendable {
  public let program: String
  public let processID: Int

  public init(program: String, processID: Int) {
    self.program = program
    self.processID = processID
  }
}
