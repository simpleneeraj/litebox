public enum EngineStatus: Equatable, Sendable {
  case running
  case stopped(isFirstStart: Bool)
  case unanswered(isFirstStart: Bool)
  case missing
  case tooOld(version: String)

  public var problem: EngineError? {
    switch self {
    case .running: nil
    case .stopped: .turnedOff
    case .unanswered: .notAnswering
    case .missing: .notInstalled
    case .tooOld(let version): .tooOld(version: version)
    }
  }
}
