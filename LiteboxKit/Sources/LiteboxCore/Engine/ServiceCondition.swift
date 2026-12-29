public enum ServiceCondition: Equatable, Sendable {
  case running
  case stopped(exitCode: Int?)
}
