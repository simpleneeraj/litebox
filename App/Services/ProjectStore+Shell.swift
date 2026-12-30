import LiteboxCore

extension ProjectStore {
  func openShell(in service: Service, of project: Project) async throws {
    let command = try await engine.shell(in: service, of: project, hasTerminal: true)
    try await TerminalApp.run(TerminalScript(command))
  }
}
