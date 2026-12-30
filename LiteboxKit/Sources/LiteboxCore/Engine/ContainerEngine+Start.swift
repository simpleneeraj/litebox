extension ContainerEngine {
  @discardableResult
  public func start(_ service: Service, in project: Project) async throws -> Platform {
    try await run(service, in: project, keepsOldSettings: false)
  }

  public func restart(_ service: Service, in project: Project) async throws -> Platform {
    try await run(service, in: project, keepsOldSettings: true)
  }

  private func run(
    _ service: Service, in project: Project, keepsOldSettings: Bool
  ) async throws -> Platform {
    do {
      return try await bringUp(service, in: project, keepsOldSettings: keepsOldSettings)
    } catch EngineError.commandFailed(let command, let reason) {
      if ["image", "build"].contains(command),
        let error = ImageError(
          reason: reason, image: service.source.imageName, platform: service.settings.platform)
      {
        throw error
      }
      throw EngineError.commandFailed(command: command, reason: Secrets(project).hide(in: reason))
    }
  }

  private func bringUp(
    _ service: Service, in project: Project, keepsOldSettings: Bool
  ) async throws -> Platform {
    let names = ProjectNames(project)
    let hosts = HostsFile(project: project, names: names, support: support)
    let containers = try await containers(of: project)
    let existing = containers.first { $0.service == service.name }
    let oldPorts = keepsOldSettings ? existing?.publishedPorts.flatMap(\.mappings) : nil
    try await checkPorts(oldPorts ?? service.publishedPorts, of: service, in: project)
    try await createNetwork(names.network)
    try hosts.write(containers)
    var arguments = RunArguments(service: service, project: project, hostsFile: hosts.url)
    if let existing, keepsOldSettings || existing.configHash == arguments.configHash {
      arguments.platform = existing.platform
      if !existing.isRunning { try await command.runToTheEnd(["start", existing.id]) }
    } else {
      arguments.platform = try await prepareImage(for: arguments, in: project)
      try await replace(existing, with: arguments)
    }
    try hosts.write(try await self.containers(of: project))
    return arguments.platform
  }

  private func replace(_ existing: ServiceContainer?, with arguments: RunArguments) async throws {
    try await createVolumes(for: arguments)
    if let existing {
      _ = try await command.run(["delete", "--force", existing.id])
    }
    try await command.runToTheEnd(arguments.all)
  }

  private func createNetwork(_ name: String) async throws {
    guard try await !names(of: "network").contains(name) else { return }
    _ = try await command.run(["network", "create", "--label", "\(ContainerLabel.project)=\(name)", name])
  }
}
