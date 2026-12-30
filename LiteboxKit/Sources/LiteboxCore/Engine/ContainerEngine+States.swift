extension ContainerEngine {
  public func restored(_ project: Project) async throws -> Project {
    let containers = try await containers(of: project)
    var project = project.withSavedPorts(of: containers)
    project.restore(try await states(in: SavedStates(project: project, containers: containers)))
    return project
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
    let hosts = HostsFile(project: project, names: ProjectNames(project), support: support)
    let current = RunArguments(service: service, project: project, hostsFile: hosts.url)
    guard saved.container(of: service)?.configHash == current.configHash else {
      return .failed(.outdated(service))
    }
    if (try? await readiness(of: service, in: project)) == .notYet { return .waiting }
    return .running(megabytes: (try? await megabytes(of: service, in: project)) ?? 0)
  }
}
