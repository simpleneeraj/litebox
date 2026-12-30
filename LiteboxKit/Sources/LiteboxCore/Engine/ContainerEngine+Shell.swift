extension ContainerEngine {
  public func shell(
    in service: Service, of project: Project, hasTerminal: Bool
  ) async throws -> ShellCommand {
    let container = try await containers(of: project).first { $0.service == service.name && $0.isRunning }
    guard let container else { throw EngineError.notRunning(service: service.name) }
    do {
      _ = try await command.run(["exec", container.id, "sh", "-c", "exit"])
    } catch EngineError.commandFailed {
      throw EngineError.noShell(service: service.name)
    }
    let options = hasTerminal ? ["--interactive", "--tty"] : ["--interactive"]
    return ShellCommand(program: command.program, arguments: ["exec"] + options + [container.id, "sh"])
  }
}
