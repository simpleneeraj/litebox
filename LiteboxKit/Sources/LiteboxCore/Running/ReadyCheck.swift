struct ReadyCheck {
  enum Result {
    case ready
    case stopped(exitCode: Int?)
    case notReady
  }

  let engine: any Engine
  let pace: Pace

  func result(for service: Service, in project: Project) async throws -> Result {
    let clock = ContinuousClock()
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
}
