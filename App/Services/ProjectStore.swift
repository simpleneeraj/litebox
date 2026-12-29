import LiteboxCore
import Observation

@Observable
final class ProjectStore {
  private(set) var projects: [Project]

  @ObservationIgnored private let engine: any Engine
  @ObservationIgnored private var tasks: [Project.ID: Task<Void, Never>] = [:]

  init(projects: [Project], engine: any Engine) {
    self.projects = projects
    self.engine = engine
  }

  var hasRunningProject: Bool {
    projects.contains { $0.phase != .off }
  }

  func project(_ id: Project.ID?) -> Project? {
    projects.first { $0.id == id }
  }

  func start(_ id: Project.ID) {
    update(id) { $0.queueServices() }
    replaceTask(of: id) { await $0.run(id) }
  }

  func stop(_ id: Project.ID) {
    guard let project = project(id) else { return }
    update(id) { $0.turnOff() }
    replaceTask(of: id) { try? await $0.engine.stop(project.services, in: project) }
  }

  func restart(_ serviceID: Service.ID, in id: Project.ID) {
    guard let project = project(id), let service = project.service(serviceID) else { return }
    update(id) { $0.setState(.waiting, of: serviceID) }
    replaceTask(of: id) {
      try? await $0.engine.stop([service], in: project)
      await $0.run(id)
    }
  }

  func apply(_ fix: PortFix, in id: Project.ID) {
    update(id) { $0.apply(fix) }
    start(id)
  }

  func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    engine.logs(of: service, in: project)
  }

  private func replaceTask(of id: Project.ID, with work: @escaping (ProjectStore) async -> Void) {
    let previous = tasks[id]
    previous?.cancel()
    tasks[id] = Task {
      await previous?.value
      await work(self)
    }
  }

  private func run(_ id: Project.ID) async {
    guard let project = project(id) else { return }
    let runner = ProjectRunner(project: project, engine: engine) { [weak self] service, state in
      await self?.update(id) { $0.setState(state, of: service) }
    }
    await runner.run()
  }

  private func update(_ id: Project.ID, _ change: (inout Project) -> Void) {
    guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
    change(&projects[index])
  }
}
