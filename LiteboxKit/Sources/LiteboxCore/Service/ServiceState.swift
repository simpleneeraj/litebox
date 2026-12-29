public enum ServiceState: Equatable, Sendable {
  case off
  case waiting
  case starting
  case running(megabytes: Int)
  case finished
  case blocked(PortConflict)
  case failed(ServiceFailure)

  public var isRunning: Bool { megabytes != nil }

  public var isReady: Bool { isRunning || self == .finished }

  public var mayHaveRunningContainer: Bool {
    switch self {
    case .off, .waiting, .finished, .blocked: false
    case .starting, .running, .failed: true
    }
  }

  public var megabytes: Int? {
    guard case .running(let megabytes) = self else { return nil }
    return megabytes
  }

  public var failure: ServiceFailure? {
    guard case .failed(let failure) = self else { return nil }
    return failure
  }
}
