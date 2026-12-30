extension ContainerEngine {
  public func restored(_ project: Project) async throws -> Project {
    let containers = try await containers(of: project)
    var project = project.withSavedPorts(of: containers)
    project.usePorts(ofRunning: containers)
    project.restorePlatforms(of: containers)
    project.restore(try await states(in: SavedStates(project: project, containers: containers)))
    return project
  }

  public func measured(_ project: Project) async throws -> Project {
    let names = ProjectNames(project)
    let running = project.services.filter(\.state.isRunning)
    guard !running.isEmpty else { return project }
    let ids = running.map { names.container(for: $0.id) }
    let json = try await command.run(["stats", "--no-stream", "--format", "json"] + ids)
    var measured = project
    for stats in try decode([ContainerStats].self, from: json) {
      guard let service = running.first(where: { names.container(for: $0.id) == stats.id }) else { continue }
      measured.setState(.running(megabytes: stats.megabytes), of: service.id)
    }
    return measured
  }

  public func withSavedPorts(_ project: Project) async throws -> Project {
    project.withSavedPorts(of: try await containers(of: project))
  }

  private func states(in saved: SavedStates) async throws -> [Service.ID: ServiceState] {
    let project = saved.project
    var states: [Service.ID: ServiceState] = [:]
    for service in saved.running {
      states[service.id] = await state(ofRunning: service, in: saved)
    }
    for service in project.services where saved.mayBeFinished(service) {
      if (try? await condition(of: service, in: project)) == .stopped(exitCode: 0) {
        states[service.id] = .finished
      }
    }
    return states
  }

  private func state(ofRunning service: Service, in saved: SavedStates) async -> ServiceState {
    let project = saved.project
    guard saved.container(of: service)?.configHash == configHash(of: service, in: project) else {
      return .failed(.outdated(service))
    }
    if (try? await readiness(of: service, in: project)) == .notYet { return .waiting }
    return .running(megabytes: nil)
  }
}
