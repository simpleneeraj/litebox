import ArgumentParser
import LiteboxCore

struct StatusCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "ps", abstract: "Show the project's services.")

  @OptionGroup var options: ProjectOptions
  @Flag(help: "Print JSON.") var json = false

  func perform(in context: CommandContext) async throws {
    let project = try await current(try options.read().project, in: context)
    if json {
      context.terminal.output(try JSONText.document(ProjectReport(project)))
    } else {
      context.terminal.output(TextTable(rows: rows(of: project)).text)
      let secrets = Secrets(project)
      for problem in project.services.compactMap(\.problem) {
        context.terminal.output("\n\(secrets.hide(in: problem.text))")
      }
    }
  }

  private func current(_ project: Project, in context: CommandContext) async throws -> Project {
    let problem = try await context.engineProblem()
    if problem == .turnedOff { return project }
    if let problem { throw problem }
    let found = try await context.engine.restored(project)
    return (try? await context.engine.measured(found)) ?? found
  }

  private func rows(of project: Project) -> [[String]] {
    [["SERVICE", "STATE", "ADDRESS", "MEMORY"]]
      + project.services.map { service in
        [
          service.name, service.problem?.title ?? service.state.code, service.addressFromMac ?? "-",
          service.state.megabytes.map { "\($0) MB" } ?? "-",
        ]
      }
  }
}
