import ArgumentParser
import LiteboxCore

struct ShellCommandLine: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "shell", abstract: "Open a shell inside a running service.")

  @Argument(help: "The service.") var service: String
  @OptionGroup var options: ProjectOptions

  func perform(in context: CommandContext) async throws {
    let project = try options.read().project
    let service = try project.requiredService(service)
    let engine = try await context.runningEngine()
    try context.attach(
      try await engine.shell(in: service, of: project, hasTerminal: context.terminal.canAttachShell))
  }
}
