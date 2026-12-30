public actor ProjectRunner {
  public typealias Update = @Sendable (Service) async -> Void

  let engine: any Engine
  let pace: Pace
  private let update: Update
  var project: Project
  var firstSeenStarting: [Service.ID: ContinuousClock.Instant] = [:]
  var heldLock: ProjectLock?
  var isWaitingForLock = false
  var keeper: ProjectLock?
  var measuring: Task<Void, Never>?
  var histories: [Service.ID: RestartHistory] = [:]

  public init(project: Project, engine: any Engine, pace: Pace = Pace(), update: @escaping Update) {
    self.project = project
    self.engine = engine
    self.pace = pace
    self.update = update
  }

  @discardableResult
  public func start() async -> Project {
    await startWaitingServices()
    return project
  }

  private func startWaitingServices() async {
    let waiting = project.services.filter { $0.state == .waiting }
    guard !waiting.isEmpty else { return }
    do {
      heldLock = try engine.lock(project)
      defer { releaseHeldLock() }
      try await engine.forgetStop(of: waiting, in: project)
      project = try await engine.withSavedPorts(project)
      await advanceAll()
    } catch {
      for service in waiting {
        await set(.failed(.notStarted(error)), for: service)
      }
    }
  }

  private func releaseHeldLock() {
    heldLock?.release()
    heldLock = nil
  }

  private func advanceAll() async {
    for service in project.services {
      guard !Task.isCancelled else { return }
      await advance(service.id)
    }
  }

  private func advance(_ id: Service.ID) async {
    guard let service = project.service(id) else { return }
    switch service.state {
    case .waiting where hasWhatItNeeds(service): await start(service)
    case .running: await restartIfStopped(service)
    default: break
    }
  }

  func hasWhatItNeeds(_ service: Service) -> Bool {
    service.settings.dependsOn.allSatisfy { project.service($0)?.state.isReady ?? true }
  }

  func lastLines(of service: Service) async -> [String] {
    (try? await engine.lastLines(Self.failureLineCount, of: service, in: project)) ?? []
  }

  func set(_ state: ServiceState, for service: Service) async {
    guard var changed = project.service(service.id) else { return }
    changed.state = state
    await replace(with: changed)
  }

  func replace(with service: Service) async {
    guard !Task.isCancelled, project.service(service.id) != service else { return }
    project.replace(service)
    await update(service)
  }
}
