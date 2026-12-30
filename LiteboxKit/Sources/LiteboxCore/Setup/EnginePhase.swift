public enum EnginePhase: Equatable, Sendable {
  case checking
  case ready
  case missing
  case tooOld(version: String)
  case starting(isFirstStart: Bool)
  case stopped
  case failed(reason: String)

  public var blocksProjects: Bool {
    self != .checking && self != .ready
  }

  public var isCheckedOnReturn: Bool {
    switch self {
    case .ready, .missing, .tooOld: true
    case .checking, .starting, .stopped, .failed: false
    }
  }

  public var isStarting: Bool {
    if case .starting = self { true } else { false }
  }
}

extension EnginePhase {
  public func allowsStart(of project: Project) -> Bool {
    guard !blocksProjects else { return false }
    switch project.phase {
    case .off, .partlyRunning: return true
    case .starting, .running, .blocked: return false
    }
  }
}
