import ArgumentParser
import Foundation
import LiteboxCore

struct UpCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "up", abstract: "Start the project and print its addresses.",
    discussion: """
      Stays open, because services restart after a crash only while \(Product.name) is open. \
      Ctrl-C stops the project and keeps its data.
      """)

  @OptionGroup var options: ProjectOptions
  @Flag(name: .shortAndLong, help: "Return once everything is ready.") var detach = false
  @Flag(help: "Leave out Compose settings \(Product.name) can't use, without asking.")
  var ignoreUnsupported = false
  @Flag(help: "Use a free port when one is taken, without asking.") var freePorts = false
  @Flag(help: "Download images even when the disk is nearly full, without asking.")
  var downloadAnyway = false
  @Flag(help: "Print JSON.") var json = false

  func perform(in context: CommandContext) async throws {
    signal(SIGPIPE, SIG_IGN)
    let compose = try options.read()
    try await agree(toLeaveOut: compose.unsupportedKeys, in: context.terminal)
    warn(about: compose.emptyVariables, in: context.terminal)
    try await prepare(context)
    let project = try await context.engine.restored(compose.project)
    let start = ProjectStart(
      context: context, usesFreePorts: freePorts, downloadsAnyway: downloadAnyway)
    let started = await start.run(project)
    let session = UpSession(runner: started.runner, project: started.project, context: context)
    try await session.finish(isDetached: detach, isJSON: json)
  }

  private func agree(toLeaveOut keys: [UnsupportedKey], in terminal: Terminal) async throws {
    guard !keys.isEmpty else { return }
    terminal.note("\(Product.name) can’t use these Compose settings:")
    for key in keys { terminal.note("  \(key.name), line \(key.line)") }
    if ignoreUnsupported { return }
    try await terminal.requireYes(
      to: Question(
        text: "Start without them?", declined: "Nothing was started.",
        unanswered: ServiceFailure(
          "Some Compose settings can’t be used",
          why: "There is no terminal to ask in, so nothing was started.",
          nextStep: "Remove them from the Compose file, or add --ignore-unsupported.")))
  }

  private func warn(about emptyVariables: [String], in terminal: Terminal) {
    guard !emptyVariables.isEmpty else { return }
    terminal.note(
      """
      Some variables in the Compose file have no value, so they are left empty: \
      \(emptyVariables.joined(separator: ", ")). Add them to the .env file next to it, then start again.
      """)
  }

  private func prepare(_ context: CommandContext) async throws {
    let problem = await EngineSetup(engine: context.engine).prepare { phase in
      guard case .starting(let isFirstStart) = phase else { return }
      context.terminal.note(
        isFirstStart
          ? "Starting Apple’s container tool. The first start can take a few minutes."
          : "Starting Apple’s container tool.")
    }
    try Task.checkCancellation()
    if let problem { throw problem }
  }
}
