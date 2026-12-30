extension ProjectRunner {
  static let failureLineCount = 20

  func restartIfStopped(_ service: Service) async {
    let condition = try? await engine.condition(of: service, in: project)
    if condition == .turnedOff { await set(.off, for: service) }
    guard case .stopped(let exitCode) = condition else { return }
    if heldLock != nil { return await settle(service, exitCode: exitCode) }
    guard !Task.isCancelled, let lock = lockToSettle() else { return }
    defer { lock.release() }
    if (try? await engine.condition(of: service, in: project)) == condition {
      await settle(service, exitCode: exitCode)
    }
  }

  private func lockToSettle() -> ProjectLock? {
    do {
      return try engine.lock(project)
    } catch {
      isWaitingForLock = error as? EngineError == .projectBusy(project.name)
      return nil
    }
  }

  private func settle(_ service: Service, exitCode: Int?) async {
    guard await shouldRestart(service, exitCode: exitCode) else { return }
    if isKeptByAnother {
      await set(.off, for: service)
    } else {
      await restart(service)
    }
  }

  private var isKeptByAnother: Bool {
    keeper == nil && engine.isKeptRunning(project)
  }

  func shouldRestart(_ service: Service, exitCode: Int?) async -> Bool {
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
    guard histories[service.id, default: RestartHistory()].allowsRestart(afterStopAt: ContinuousClock.now)
    else {
      histories[service.id] = nil
      await set(.failed(.keepsStopping(service, lastLines: await lastLines(of: service))), for: service)
      return false
    }
    return true
  }
}
