public struct ShellCommand: Equatable, Sendable {
  public let program: String
  public let arguments: [String]

  public init(program: String, arguments: [String]) {
    self.program = program
    self.arguments = arguments
  }
}
