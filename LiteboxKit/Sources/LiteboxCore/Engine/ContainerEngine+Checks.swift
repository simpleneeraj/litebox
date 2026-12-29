extension ContainerEngine {
  public func condition(of service: Service, in project: Project) async throws -> ServiceCondition {
    let container = try await containers(of: project).first { $0.service == service.name }
    guard let container else { return .stopped(exitCode: nil) }
    guard !container.isRunning else { return .running }
    let bootLog = try await command.run(["logs", "--boot", container.id])
    return .stopped(exitCode: ExitCode.last(of: container.id, in: bootLog))
  }

  public func readiness(of service: Service, in project: Project) async throws -> Readiness {
    let id = ProjectNames(project).container(for: service.id)
    if let check = service.settings.healthCheck {
      return try await output(of: check.command, in: id, within: check.timeout) == nil ? .notYet : .ready
    }
    let table = ["cat", "/proc/net/tcp", "/proc/net/tcp6"]
    guard let port = service.containerPort,
      let text = try await output(of: table, in: id, within: .seconds(10))
    else { return .unknown }
    return OpenPorts.ports(in: text).contains(port) ? .ready : .notYet
  }

  private func output(
    of arguments: [String], in container: String, within timeout: Duration
  ) async throws -> String? {
    let result = try await withThrowingTaskGroup(of: String?.self) { group in
      group.addTask {
        do {
          return try await command.run(["exec", container] + arguments)
        } catch EngineError.commandFailed {
          return nil
        }
      }
      group.addTask {
        try await Task.sleep(for: timeout)
        return nil
      }
      defer { group.cancelAll() }
      return try await group.next() ?? nil
    }
    try Task.checkCancellation()
    return result
  }
}
