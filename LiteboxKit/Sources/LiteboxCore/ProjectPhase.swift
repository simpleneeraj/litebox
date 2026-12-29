public enum ProjectPhase: Equatable, Sendable {
  case off
  case starting(ready: Int)
  case running
  case blocked
}
