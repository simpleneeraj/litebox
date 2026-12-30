import AppKit
import LiteboxCore

struct CommandContext: Sendable {
  var engine: any Engine = ContainerEngine()
  var terminal = Terminal()
  var pace = Pace()
  var mac = Mac.current
  var openInBrowser: @Sendable (URL) -> Bool = { NSWorkspace.shared.open($0) }
  var attach: @Sendable (ShellCommand) throws -> Void = { try $0.replaceThisProgram() }

  func runningEngine() async throws -> any Engine {
    if let problem = try await engineProblem() { throw problem }
    return engine
  }

  func engineProblem() async throws -> EngineError? {
    let problem = await engine.status().problem
    try Task.checkCancellation()
    return problem
  }
}
