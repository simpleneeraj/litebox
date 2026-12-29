struct SavedStates {
  let project: Project
  let containers: [ServiceContainer]

  var running: [Service] {
    project.services.filter { container(of: $0)?.isRunning == true }
  }

  func mayBeFinished(_ service: Service) -> Bool {
    guard let container = container(of: service), !container.isRunning else { return false }
    guard service.settings.restart != .always else { return false }
    return isNeededByARunningService(service) || startedWithTheOthers(container)
  }

  private func isNeededByARunningService(_ service: Service) -> Bool {
    running.contains { $0.settings.dependsOn.contains(service.id) }
  }

  private func startedWithTheOthers(_ container: ServiceContainer) -> Bool {
    let firstStart = containers.filter(\.isRunning).compactMap(\.startDate).min()
    guard let firstStart, let start = container.startDate else { return false }
    return start >= firstStart
  }

  func container(of service: Service) -> ServiceContainer? {
    containers.first { $0.service == service.name }
  }
}
