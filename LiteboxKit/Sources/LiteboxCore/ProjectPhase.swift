public enum ProjectPhase: Equatable, Sendable {
  case off
  case starting(ready: Int)
  case partlyRunning(ready: Int)
  case running
  case blocked
}
