extension ContainerEngine {
  public func condition(of service: Service, in project: Project) async throws -> ServiceCondition {
    let container = try await containers(of: project).first { $0.service == service.name }
    if container?.isRunning == true { return .running }
    if StoppedServices(project: project, support: support).names.contains(service.name) { return .turnedOff }
    guard let container else { return .stopped(exitCode: nil) }
    let bootLog = try await command.run(["logs", "--boot", container.id])
    return .stopped(exitCode: ExitCode.last(of: container.id, in: bootLog))
  }

  public func readiness(of service: Service, in project: Project) async throws -> Readiness {
    guard try await !hasOtherSettings(service, in: project) else { return .unknown }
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

  private func hasOtherSettings(_ service: Service, in project: Project) async throws -> Bool {
    let container = try await containers(of: project).first { $0.service == service.name }
    guard let hash = container?.configHash else { return false }
    return hash != configHash(of: service, in: project)
  }

  func configHash(of service: Service, in project: Project) -> String {
    let hosts = HostsFile(project: project, names: ProjectNames(project), support: support)
    return RunArguments(service: service, project: project, hostsFile: hosts.url).configHash
  }

  private func output(
    of arguments: [String], in container: String, within timeout: Duration
  ) async throws -> String? {
    try await withTimeLimit(timeout) {
      do {
        return try await command.run(["exec", container] + arguments)
      } catch EngineError.commandFailed {
        return nil
      }
    } ?? nil
  }
}
