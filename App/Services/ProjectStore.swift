import LiteboxCore
import Observation

@Observable
final class ProjectStore {
  var projects: [Project]
  var enginePhase = EnginePhase.checking
  var unreadableFolders: [String] = []
  var unsupportedProject: ComposeProject?
  var openFailure: OpenFailure?

  @ObservationIgnored let engine: any Engine
  @ObservationIgnored let recents: RecentFolders
  @ObservationIgnored var acceptedKeys: [Project.ID: Set<String>] = [:]
  @ObservationIgnored var engineTask: Task<Void, Never>?
  @ObservationIgnored let tasks = ProjectTasks()

  init(projects: [Project] = [], engine: any Engine, recents: RecentFolders = RecentFolders()) {
    self.projects = projects
    self.engine = engine
    self.recents = recents
  }

  var hasRunningProject: Bool {
    projects.contains { $0.phase != .off }
  }

  func project(_ id: Project.ID?) -> Project? {
    projects.first { $0.id == id }
  }

  func restoreStates() {
    for project in projects where !tasks.hasTask(for: project.id) {
      followAgain(project.id)
    }
  }

  func start(_ id: Project.ID) {
    guard project(id)?.phase != .off || rereadFile(of: id) else { return }
    startServices(of: id)
  }

  func startServices(of id: Project.ID) {
    update(id) { $0.queueServices() }
    tasks.change(id) { await self.startedRunner(for: id) }
  }

  func stop(_ id: Project.ID) {
    guard let project = project(id) else { return }
    update(id) { $0.turnOff() }
    tasks.change(id) {
      await self.stop(project)
      return self.runner(for: id)
    }
  }

  func restart(_ serviceID: Service.ID, in id: Project.ID) {
    guard let project = project(id), let service = project.service(serviceID) else { return }
    update(id) { $0.queueRestart(of: serviceID) }
    tasks.change(id) {
      await self.stop(project, only: service)
      return await self.startedRunner(for: id)
    }
  }

  private func stop(_ project: Project, only service: Service? = nil) async {
    do {
      if let service {
        try await engine.stop([service], in: project)
      } else {
        try await engine.stop(project)
      }
    } catch EngineError.notInstalled {
      return
    } catch {
      guard !Task.isCancelled else { return }
      update(project.id) { $0.showFailedStop(of: service?.id, startingFrom: project, error: error) }
    }
  }

  func update(_ id: Project.ID, _ change: (inout Project) -> Void) {
    guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
    change(&projects[index])
  }
}
