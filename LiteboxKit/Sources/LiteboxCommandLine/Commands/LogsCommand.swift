import ArgumentParser
import LiteboxCore

struct LogsCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "logs",
    abstract: "Show the last \(LogLimit.shownLines) log lines of one service, or of each one.")

  @Argument(help: "The service. Without it, every service that has a log.") var service: String?
  @OptionGroup var options: ProjectOptions
  @Flag(name: .shortAndLong, help: "Keep showing new lines until you press Ctrl-C.") var follow = false
  @Flag(help: "Print one JSON object per line.") var json = false

  func perform(in context: CommandContext) async throws {
    let project = try options.read().project
    let chosen = try service.map { [try project.requiredService($0)] } ?? project.services
    let engine = try await context.runningEngine()
    let started = Set(try await engine.containers(of: project).map(\.service))
    let services = chosen.filter { started.contains($0.name) }
    guard !services.isEmpty else {
      throw ServiceFailure(
        "\(service ?? project.name) has no log yet", why: "It hasn’t been started.",
        nextStep: "Run litebox up, then try again.")
    }
    let printer = LogPrinter(services: services, isJSON: json, output: context.terminal.output)
    if follow {
      try await self.follow(services, of: project, in: engine, printer: printer)
    } else {
      for service in services {
        let lines = try await engine.lastLines(LogLimit.shownLines, of: service, in: project)
        for line in lines { try printer.show(line, from: service) }
      }
    }
  }

  private func follow(
    _ services: [Service], of project: Project, in engine: any Engine, printer: LogPrinter
  ) async throws {
    try await withThrowingTaskGroup { group in
      for service in services {
        group.addTask {
          for await line in engine.logs(of: service, in: project) { try printer.show(line, from: service) }
        }
      }
      try await group.waitForAll()
    }
    try Task.checkCancellation()
  }
}
