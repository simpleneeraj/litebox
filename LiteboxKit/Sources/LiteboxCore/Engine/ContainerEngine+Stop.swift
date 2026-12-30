extension ContainerEngine {
  public func stop(_ project: Project) async throws {
    let lock = try lock(project)
    defer { lock.release() }
    try await stop(try await containers(of: project), of: project.services, in: project)
  }

  public func stop(_ services: [Service], in project: Project) async throws {
    let lock = try lock(project)
    defer { lock.release() }
    let names = Set(services.map(\.name))
    let chosen = try await containers(of: project).filter { names.contains($0.service) }
    try await stop(chosen, of: services, in: project)
  }

  public func forgetStop(of services: [Service], in project: Project) async throws {
    try StoppedServices(project: project, support: support).remove(Set(services.map(\.name)))
  }

  private func stop(
    _ containers: [ServiceContainer], of services: [Service], in project: Project
  ) async throws {
    let stopped = StoppedServices(project: project, support: support)
    let names = Set(services.map(\.name) + containers.map(\.service)).subtracting(stopped.names)
    try stopped.add(names)
    let running = containers.filter(\.isRunning).map(\.id)
    guard !running.isEmpty else { return }
    do {
      try await command.runToTheEnd(["stop"] + running)
    } catch {
      try stopped.remove(names)
      throw error
    }
  }
}
