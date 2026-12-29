public actor ProjectRunner {
  public typealias Update = @Sendable (Service.ID, ServiceState) async -> Void

  private enum StartResult {
    case ready
    case stopped(exitCode: Int?)
    case notReady
  }

  private let engine: any Engine
  private let pace: Pace
  private let clock = ContinuousClock()
  private let update: Update
  private var project: Project
  private var histories: [Service.ID: RestartHistory] = [:]

  public init(project: Project, engine: any Engine, pace: Pace = Pace(), update: @escaping Update) {
    self.project = project
    self.engine = engine
    self.pace = pace
    self.update = update
  }

  public func run() async {
    repeat {
      for service in project.services {
        guard !Task.isCancelled else { return }
        await advance(service.id)
      }
      try? await Task.sleep(for: pace.crashCheck)
    } while !Task.isCancelled && project.services.contains { $0.state.isRunning }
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
      !Task.isCancelled
    else { return }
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
        isDone = try await !needsAnotherStart(service, after: waitUntilReady(service))
      }
    } catch let conflict as PortConflict {
      await set(.blocked(conflict), for: service)
    } catch {
      await set(.failed(.engine(error)), for: service)
    }
  }

  private func needsAnotherStart(_ service: Service, after result: StartResult) async throws -> Bool {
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

  private func shouldRestart(_ service: Service, exitCode: Int?) async -> Bool {
    let policy = service.settings.restart
    if exitCode == 0 && policy != .always {
      await set(.finished, for: service)
      return false
    }
    guard policy != .never else {
      let failure = ServiceFailure.stopped(
        service, exitCode: exitCode, lastLines: await lastLines(of: service))
      await set(.failed(failure), for: service)
      return false
    }
    guard histories[service.id, default: RestartHistory()].allowsRestart(afterStopAt: clock.now) else {
      histories[service.id] = nil
      await set(.failed(.keepsStopping(service, lastLines: await lastLines(of: service))), for: service)
      return false
    }
    return true
  }

  private func waitUntilReady(_ service: Service) async throws -> StartResult {
    let start = clock.now
    let limit = longestWait(for: service)
    while true {
      if case .stopped(let exitCode) = try await engine.condition(of: service, in: project) {
        return .stopped(exitCode: exitCode)
      }
      let elapsed = clock.now - start
      switch try await engine.readiness(of: service, in: project) {
      case .ready: return .ready
      case .unknown where elapsed >= pace.settling: return .ready
      case .notYet where elapsed >= limit: return needsProof(service) ? .notReady : .ready
      case .notYet, .unknown: try await Task.sleep(for: pace.readyCheck)
      }
    }
  }

  private func longestWait(for service: Service) -> Duration {
    guard let check = service.settings.healthCheck else { return pace.longestPortWait }
    return check.startPeriod + (check.interval + check.timeout) * check.retries
  }

  private func needsProof(_ service: Service) -> Bool {
    service.settings.healthCheck != nil || service.macPort != nil
  }

  private func lastLines(of service: Service) async -> [String] {
    (try? await engine.lastLines(of: service, in: project)) ?? []
  }

  private func set(_ state: ServiceState, for service: Service) async {
    guard !Task.isCancelled else { return }
    project.setState(state, of: service.id)
    await update(service.id, state)
  }
}
