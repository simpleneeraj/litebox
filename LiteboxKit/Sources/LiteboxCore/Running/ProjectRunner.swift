public actor ProjectRunner {
  public typealias Update = @Sendable (Service) async -> Void

  private let engine: any Engine
  private let pace: Pace
  private let update: Update
  private var project: Project
  private var heldLock: ProjectLock?
  var histories: [Service.ID: RestartHistory] = [:]

  public init(project: Project, engine: any Engine, pace: Pace = Pace(), update: @escaping Update) {
    self.project = project
    self.engine = engine
    self.pace = pace
    self.update = update
  }

  public func run() async {
    await startWaitingServices()
    repeat {
      await advanceAll()
      try? await Task.sleep(for: pace.crashCheck)
    } while !Task.isCancelled && project.services.contains { $0.state.isRunning }
  }

  private func startWaitingServices() async {
    let waiting = project.services.filter { $0.state == .waiting }
    guard !waiting.isEmpty else { return }
    do {
      heldLock = try engine.lock(project)
      defer { releaseHeldLock() }
      project = try await engine.withSavedPorts(project)
      await advanceAll()
    } catch {
      for service in waiting {
        await set(.failed(.engine(error)), for: service)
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

  private func hasWhatItNeeds(_ service: Service) -> Bool {
    service.settings.dependsOn.allSatisfy { project.service($0)?.state.isReady ?? true }
  }

  private func restartIfStopped(_ service: Service) async {
    guard case .stopped(let exitCode) = try? await engine.condition(of: service, in: project),
      !Task.isCancelled, let lock = heldLock ?? (try? engine.lock(project))
    else { return }
    defer { if heldLock == nil { lock.release() } }
    if await shouldRestart(service, exitCode: exitCode) {
      await start(service)
    }
  }

  private func start(_ service: Service) async {
    await set(.starting, for: service)
    do {
      var isDone = false
      while !isDone {
        try await engine.start(service, in: project)
        isDone = try await !needsAnotherStart(service, after: readyCheck.result(for: service, in: project))
      }
    } catch let conflict as PortConflict {
      await set(.blocked(conflict), for: service)
    } catch {
      await set(.failed(.engine(error)), for: service)
    }
  }

  private func needsAnotherStart(_ service: Service, after result: ReadyCheck.Result) async throws -> Bool {
    switch result {
    case .ready:
      await set(.running(megabytes: try await engine.megabytes(of: service, in: project)), for: service)
      return false
    case .notReady:
      await set(.failed(.notReady(service, lastLines: await lastLines(of: service))), for: service)
      return false
    case .stopped(let exitCode):
      guard await shouldRestart(service, exitCode: exitCode) else { return false }
      try await Task.sleep(for: pace.readyCheck)
      return true
    }
  }

  private var readyCheck: ReadyCheck { ReadyCheck(engine: engine, pace: pace) }

  func lastLines(of service: Service) async -> [String] {
    (try? await engine.lastLines(of: service, in: project)) ?? []
  }

  func set(_ state: ServiceState, for service: Service) async {
    guard !Task.isCancelled else { return }
    project.setState(state, of: service.id)
    if let changed = project.service(service.id) { await update(changed) }
  }
}
