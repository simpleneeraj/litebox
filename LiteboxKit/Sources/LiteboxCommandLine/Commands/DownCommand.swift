import ArgumentParser
import LiteboxCore

struct DownCommand: ProjectCommand {
  static let configuration = CommandConfiguration(
    commandName: "down", abstract: "Stop the project and keep its data.")

  @OptionGroup var options: ProjectOptions
  @Flag(help: "Also delete the project's volumes, after showing them and asking.") var volumes = false
  @Flag(help: "Delete the volumes without asking.") var yes = false
  @Flag(help: "Print JSON.") var json = false

  func perform(in context: CommandContext) async throws {
    let project = try options.read().project
    let problem = try await context.engineProblem()
    if problem == .turnedOff, !volumes { return try report([], removed: [], of: project, in: context) }
    if let problem { throw problem }

    let engine = context.engine
    let unwanted = volumes ? try await engine.volumes(of: project) : []
    try await agree(toDelete: unwanted, of: project, in: context.terminal)
    let running = try await engine.runningServices(of: project)
    try await engine.stop(project)
    if !unwanted.isEmpty { try await engine.remove(unwanted, of: project) }
    let current = project.services.map(\.name)
    let stopped = current.filter(running.contains) + running.filter { !current.contains($0) }
    try report(stopped, removed: unwanted, of: project, in: context)
  }

  private func agree(
    toDelete unwanted: [ProjectVolume], of project: Project, in terminal: Terminal
  ) async throws {
    guard !unwanted.isEmpty else { return }
    let list = unwanted.map { "  \($0.name), \($0.sizeText)" }.joined(separator: "\n")
    terminal.note("These volumes of \(project.name) and all their data will be deleted:\n\(list)")
    if yes { return }
    try await terminal.requireYes(
      to: Question(
        text: "Delete them for good?", declined: "Nothing was changed.",
        unanswered: ServiceFailure(
          "Deleting volumes needs your answer",
          why: "There is no terminal to ask in, so nothing was changed.",
          nextStep: "Run it in a terminal, or add --yes.")))
  }

  private func report(
    _ stopped: [String], removed: [ProjectVolume], of project: Project, in context: CommandContext
  ) throws {
    if json {
      let report = DownReport(project: project, stopped: stopped, removed: removed)
      return context.terminal.output(try JSONText.document(report))
    }
    if stopped.isEmpty {
      context.terminal.note("\(project.name) wasn’t running.")
    } else {
      context.terminal.note("Stopped \(stopped.joined(separator: ", ")).")
    }
    if !removed.isEmpty {
      context.terminal.note("Deleted \(removed.map(\.name).joined(separator: ", ")).")
    } else if volumes {
      context.terminal.note("\(project.name) has no volumes.")
    } else {
      context.terminal.note("Its data is kept.")
    }
  }
}
