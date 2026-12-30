import LiteboxCore

extension ProjectStore {
  func followAgain(_ id: Project.ID) {
    tasks.follow(id) { self.runner(for: id) }
  }

  func startedRunner(for id: Project.ID) async -> ProjectRunner? {
    let runner = runner(for: id)
    await runner?.start()
    return runner
  }

  func runner(for id: Project.ID) -> ProjectRunner? {
    guard let project = project(id) else { return nil }
    return ProjectRunner(project: project, engine: engine) { [weak self] service in
      await self?.update(id) { $0.replace(service) }
    }
  }
}
