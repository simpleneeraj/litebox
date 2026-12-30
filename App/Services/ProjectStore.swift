import LiteboxCore
import Observation

@Observable
final class ProjectStore {
  var projects: [Project]
  var unreadableFolders: [String] = []
  var unsupportedProject: ComposeProject?
  var openFailure: OpenFailure?

  @ObservationIgnored let engine: any Engine
  @ObservationIgnored let recents: RecentFolders
  @ObservationIgnored var acceptedKeys: [Project.ID: Set<String>] = [:]
  @ObservationIgnored private var tasks: [Project.ID: Task<Void, Never>] = [:]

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
    for project in projects where tasks[project.id] == nil {
      replaceTask(of: project.id) { await $0.restore(project) }
    }
  }

  func start(_ id: Project.ID) {
    guard project(id)?.phase != .off || rereadFile(of: id) else { return }
    startServices(of: id)
  }

  private func startServices(of id: Project.ID) {
    update(id) { $0.queueServices() }
    replaceTask(of: id) { await $0.run(id) }
  }

  func stop(_ id: Project.ID) {
    guard let project = project(id) else { return }
    update(id) { $0.turnOff() }
    replaceTask(of: id) { await $0.stop(project.services, in: project) }
  }

  func restart(_ serviceID: Service.ID, in id: Project.ID) {
    guard let project = project(id), let service = project.service(serviceID) else { return }
    update(id) { $0.setState(.waiting, of: serviceID) }
    replaceTask(of: id) {
      await $0.stop([service], in: project)
      await $0.run(id)
    }
  }

  func apply(_ fix: PortFix, in id: Project.ID) {
    update(id) { $0.apply(fix) }
    startServices(of: id)
  }

  func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    engine.logs(of: service, in: project)
  }

  func replaceTask(of id: Project.ID, with work: @escaping (ProjectStore) async -> Void) {
    let previous = tasks[id]
    previous?.cancel()
    tasks[id] = Task {
      await previous?.value
      await work(self)
    }
  }

  func restore(_ project: Project) async {
    guard let saved = await saved(project), !Task.isCancelled else { return }
    update(project.id) { $0 = saved }
    guard saved.phase != .off else { return }
    await run(project.id)
  }

  private func saved(_ project: Project) async -> Project? {
    for _ in 1...3 {
      if let saved = try? await engine.restored(project) { return saved }
      try? await Task.sleep(for: .seconds(1))
    }
    return nil
  }

  private func stop(_ services: [Service], in project: Project) async {
    do {
      try await engine.stop(services, in: project)
    } catch EngineError.notInstalled {
      return
    } catch {
      guard !Task.isCancelled else { return }
      for service in services where service.state.mayHaveRunningContainer {
        update(project.id) { $0.setState(.failed(.engine(error)), of: service.id) }
      }
    }
  }

  private func run(_ id: Project.ID) async {
    guard let project = project(id) else { return }
    let runner = ProjectRunner(project: project, engine: engine) { [weak self] service in
      await self?.update(id) { $0.replace(service) }
    }
    await runner.run()
  }

  func update(_ id: Project.ID, _ change: (inout Project) -> Void) {
    guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
    change(&projects[index])
  }
}
