import LiteboxCore
import Observation

@Observable
final class ProjectStore {
  private(set) var projects: [Project]

  @ObservationIgnored private let engine: any Engine
  @ObservationIgnored private var startTasks: [Project.ID: Task<Void, Never>] = [:]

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
    startTasks[id]?.cancel()
    startTasks[id] = Task { await startWaitingServices(in: id) }
  }

  func stop(_ id: Project.ID) {
    guard let project = project(id) else { return }
    startTasks[id]?.cancel()
    update(id) { $0.turnOff() }
    startTasks[id] = Task { try? await engine.stop(project) }
  }

  func restart(_ serviceID: Service.ID, in id: Project.ID) {
    update(id) { $0.setState(.waiting, of: serviceID) }
    start(id)
  }

  func apply(_ fix: PortFix, in id: Project.ID) {
    update(id) { $0.apply(fix) }
    start(id)
  }

  func logs(of service: Service, in project: Project) -> AsyncStream<String> {
    engine.logs(of: service, in: project)
  }

  private func startWaitingServices(in id: Project.ID) async {
    guard let project = project(id) else { return }
    for service in project.services where service.state == .waiting {
      update(id) { $0.setState(.starting, of: service.id) }
      let state = await started(service, in: project)
      guard !Task.isCancelled else { return }
      update(id) { $0.setState(state, of: service.id) }
      guard state.isRunning else { return }
    }
  }

  private func started(_ service: Service, in project: Project) async -> ServiceState {
    do {
      return .running(megabytes: try await engine.start(service, in: project))
    } catch let conflict as PortConflict {
      return .blocked(conflict)
    } catch {
      return .off
    }
  }

  private func update(_ id: Project.ID, _ change: (inout Project) -> Void) {
    guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
    change(&projects[index])
  }
}
