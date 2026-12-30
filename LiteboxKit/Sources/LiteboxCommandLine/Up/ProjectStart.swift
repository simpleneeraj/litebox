import LiteboxCore

struct ProjectStart {
  let context: CommandContext
  let usesFreePorts: Bool
  let downloadsAnyway: Bool

  func run(_ project: Project) async -> (runner: ProjectRunner, project: Project) {
    let progress = UpProgress(project: project, note: context.terminal.note)
    var project = project
    if downloadsAnyway { project.downloadAnyway() }
    while true {
      project.queueServices()
      let runner = ProjectRunner(project: project, engine: context.engine, pace: context.pace) {
        await progress.show($0)
      }
      project = await runner.start()
      guard !Task.isCancelled, await solveProblem(in: &project) else { return (runner, project) }
    }
  }

  private func solveProblem(in project: inout Project) async -> Bool {
    if let conflict = project.conflict, conflict.hasFreePort {
      guard await isAccepted(usesFreePorts, "Use port \(conflict.freePort) instead?") else { return false }
      project.apply(.useFreePort)
      return true
    }
    guard !downloadsAnyway, project.services.contains(where: { $0.state.failure?.canDownloadAnyway == true }),
      await context.terminal.ask("Download anyway?") == true
    else { return false }
    project.downloadAnyway()
    return true
  }

  private func isAccepted(_ flag: Bool, _ question: String) async -> Bool {
    if flag { return true }
    return await context.terminal.ask(question) == true
  }
}
