extension ProjectRunner {
  @discardableResult
  public func watch() async -> Project {
    keeper = try? engine.keepRunning(project)
    defer { releaseKeeper() }
    repeat {
      await takeInServicesStartedElsewhere()
      await restartStoppedServices()
      try? await Task.sleep(for: pace.crashCheck)
    } while !Task.isCancelled && project.services.contains { $0.state.isRunning }
    return project
  }

  private func takeInServicesStartedElsewhere() async {
    let others = project.services.filter { !$0.state.isRunning }
    guard !others.isEmpty, let running = try? await engine.runningServices(of: project) else { return }
    for service in others where running.contains(service.name) {
      let readiness = try? await engine.readiness(of: service, in: project)
      guard let readiness, readiness != .notYet else { continue }
      await set(.running(megabytes: nil), for: service)
    }
  }

  private func restartStoppedServices() async {
    for service in project.services where service.state.isRunning {
      guard !Task.isCancelled else { return }
      await restartIfStopped(service)
    }
  }

  private func releaseKeeper() {
    keeper?.release()
    keeper = nil
  }
}
