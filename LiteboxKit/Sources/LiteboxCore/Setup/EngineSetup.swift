public struct EngineSetup: Sendable {
  public typealias Update = @Sendable (EnginePhase) async -> Void

  private let engine: any Engine

  public init(engine: any Engine) {
    self.engine = engine
  }

  @discardableResult
  public func prepare(update: Update) async -> EngineError? {
    let status = await check(update: update)
    guard !Task.isCancelled else { return status.problem }
    switch status {
    case .stopped(let isFirstStart), .unanswered(let isFirstStart):
      return await start(isFirstStart: isFirstStart, update: update)
    case .running, .missing, .tooOld:
      return status.problem
    }
  }

  private func start(isFirstStart: Bool, update: Update) async -> EngineError? {
    await update(.starting(isFirstStart: isFirstStart))
    do {
      try await engine.startService(isFirstStart: isFirstStart)
      await update(.ready)
      return nil
    } catch {
      let reason = (error as? EngineError)?.failureReason ?? error.localizedDescription
      if !Task.isCancelled { await update(.failed(reason: reason)) }
      return .didNotStart(reason: reason)
    }
  }

  @discardableResult
  public func check(update: Update) async -> EngineStatus {
    let status = await engine.status()
    guard !Task.isCancelled else { return status }
    switch status {
    case .running: await update(.ready)
    case .missing: await update(.missing)
    case .tooOld(let version): await update(.tooOld(version: version))
    case .stopped, .unanswered: break
    }
    return status
  }
}
