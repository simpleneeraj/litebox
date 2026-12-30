public enum ServiceCondition: Equatable, Sendable {
  case running
  case turnedOff
  case stopped(exitCode: Int?)
}
