public actor ProjectRunner {
  public typealias Update = @Sendable (Service.ID, ServiceState) async -> Void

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

  private var readyCheck: ReadyCheck { ReadyCheck(engine: engine, pace: pace) }

  private func lastLines(of service: Service) async -> [String] {
    (try? await engine.lastLines(of: service, in: project)) ?? []
  }

  private func set(_ state: ServiceState, for service: Service) async {
    guard !Task.isCancelled else { return }
    project.setState(state, of: service.id)
    await update(service.id, state)
  }
}
