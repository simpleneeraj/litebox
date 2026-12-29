public enum ServiceState: Equatable, Sendable {
  case off
  case waiting
  case starting
  case running(megabytes: Int)
  case blocked(PortConflict)

  public var isRunning: Bool { megabytes != nil }

  public var megabytes: Int? {
    guard case .running(let megabytes) = self else { return nil }
    return megabytes
  }
}
