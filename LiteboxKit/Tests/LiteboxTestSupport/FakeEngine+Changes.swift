@testable import LiteboxCore

extension FakeEngine {
  var locks: Int { lockCount.withLock { $0 } }

  func volumes(of project: Project) -> [ProjectVolume] { projectVolumes }

  func restart(_ service: Service, in project: Project) throws -> Platform {
    restarts.append(service.name)
    return try start(service, in: project)
  }

  func folders() -> [String] { [] }

  func measured(_ project: Project) async throws -> Project {
    try await whileMeasuring?()
    var project = project
    for service in project.services where service.state == .running(megabytes: nil) {
      project.setState(.running(megabytes: 20), of: service.id)
    }
    return project
  }

  func forgetStop(of services: [Service], in project: Project) {}

  nonisolated func changes() -> AsyncStream<ProjectChanges> {
    AsyncStream { $0.finish() }
  }

  nonisolated func keepRunning(_ project: Project) throws -> ProjectLock {
    try ProjectLock(keeping: project, support: support)
  }

  nonisolated func isKeptRunning(_ project: Project) -> Bool {
    ProjectLock.isKept(project, support: support)
  }
}
